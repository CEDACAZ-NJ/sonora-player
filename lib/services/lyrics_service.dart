import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/lyrics_data.dart';
import '../models/track.dart';

/// Servicio offline de letras sin dependencias pesadas.
/// 1) Busca archivo `.lrc` hermano en la misma carpeta del audio.
/// 2) Lee etiquetas incrustadas ligeras en Dart puro (ID3v2 USLT en MP3,
///    Vorbis Comments en FLAC/OGG, y átomo `©lyr` en M4A/MP4).
class LyricsService {
  static const int _maxCachedTracks = 16;

  final LinkedHashMap<int, LyricsData?> _cache = LinkedHashMap();

  static final RegExp _lrcTimestampRegex =
      RegExp(r'\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]');
  static final RegExp _lrcOffsetRegex =
      RegExp(r'^\[offset:\s*([+-]?\d+)\s*\]$', caseSensitive: false);
  static final RegExp _lrcMetaTagRegex =
      RegExp(r'^\[(ti|ar|al|au|by|re|ve|length|id):.*\]$', caseSensitive: false);

  Future<LyricsData?> loadLyrics(Track track) async {
    if (_cache.containsKey(track.id)) {
      final cached = _cache.remove(track.id);
      _cache[track.id] = cached;
      return cached;
    }

    LyricsData? result;

    // 1. Archivo .lrc junto al archivo de audio
    result = await _tryLoadSidecarLrc(track.filePath);

    // 2. Etiquetas incrustadas dentro del propio audio
    result ??= await _tryLoadEmbeddedLyrics(track);

    _cache[track.id] = result;
    while (_cache.length > _maxCachedTracks) {
      _cache.remove(_cache.keys.first);
    }
    return result;
  }

  Future<LyricsData?> _tryLoadSidecarLrc(String audioPath) async {
    if (audioPath.isEmpty) return null;
    final dotIdx = audioPath.lastIndexOf('.');
    final basePath = dotIdx > 0 ? audioPath.substring(0, dotIdx) : audioPath;

    for (final ext in const ['.lrc', '.LRC']) {
      try {
        final file = File('$basePath$ext');
        if (!await file.exists()) continue;
        final bytes = await file.readAsBytes();
        final text = _decodeTextBestEffort(bytes);
        final parsed = parseLyricsText(text, sourceLabel: 'Archivo .lrc');
        if (parsed != null && !parsed.isEmpty) return parsed;
      } catch (_) {
        // Sin acceso o archivo ilegible: continuar silenciosamente.
      }
    }
    return null;
  }

  Future<LyricsData?> _tryLoadEmbeddedLyrics(Track track) async {
    if (track.filePath.isEmpty) return null;
    final file = File(track.filePath);
    if (!await file.exists()) return null;

    try {
      final ext = track.extension.toLowerCase();
      String? raw;
      if (ext == 'mp3') {
        raw = await _readMp3Uslt(file);
      } else if (ext == 'flac') {
        raw = await _readFlacVorbisLyrics(file);
      } else if (ext == 'm4a' || ext == 'mp4' || ext == 'aac') {
        raw = await _readMp4Lyrics(file);
      } else if (ext == 'ogg') {
        raw = await _readOggVorbisLyrics(file);
      } else {
        // Intento genérico por si el archivo lleva cabecera ID3v2
        raw = await _readMp3Uslt(file);
      }

      if (raw == null || raw.trim().isEmpty) return null;
      return parseLyricsText(raw, sourceLabel: 'Etiqueta del archivo');
    } catch (_) {
      return null;
    }
  }

  /// Parsea texto LRC (con marcas `[mm:ss.xx]`) o letra plana sin sincronizar.
  static LyricsData? parseLyricsText(
    String raw, {
    required String sourceLabel,
  }) {
    final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    if (normalized.isEmpty) return null;

    final rawLines = normalized.split('\n');
    int offsetMs = 0;
    final syncedLines = <LyricLine>[];

    for (final line in rawLines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final offsetMatch = _lrcOffsetRegex.firstMatch(trimmed);
      if (offsetMatch != null) {
        offsetMs = int.tryParse(offsetMatch.group(1) ?? '0') ?? 0;
        continue;
      }
      if (_lrcMetaTagRegex.hasMatch(trimmed)) continue;

      final matches = _lrcTimestampRegex.allMatches(trimmed).toList();
      if (matches.isNotEmpty) {
        final lyricText = trimmed.replaceAll(_lrcTimestampRegex, '').trim();
        for (final m in matches) {
          final min = int.tryParse(m.group(1) ?? '0') ?? 0;
          final sec = int.tryParse(m.group(2) ?? '0') ?? 0;
          final fracStr = m.group(3);
          int ms = 0;
          if (fracStr != null) {
            if (fracStr.length == 1) {
              ms = (int.tryParse(fracStr) ?? 0) * 100;
            } else if (fracStr.length == 2) {
              ms = (int.tryParse(fracStr) ?? 0) * 10;
            } else {
              ms = int.tryParse(fracStr.substring(0, 3)) ?? 0;
            }
          }
          final totalMs = (min * 60000 + sec * 1000 + ms + offsetMs).clamp(0, 1 << 30);
          if (lyricText.isNotEmpty) {
            syncedLines.add(
              LyricLine(
                text: lyricText,
                timestamp: Duration(milliseconds: totalMs),
              ),
            );
          }
        }
      }
    }

    if (syncedLines.isNotEmpty) {
      syncedLines.sort(
        (a, b) => (a.timestamp ?? Duration.zero).compareTo(b.timestamp ?? Duration.zero),
      );
      return LyricsData(
        lines: syncedLines,
        isSynced: true,
        sourceLabel: sourceLabel,
      );
    }

    // Letra plana no sincronizada
    final plainLines = rawLines
        .map((l) => l.trim())
        .where((l) => !_lrcMetaTagRegex.hasMatch(l))
        .map((l) => LyricLine(text: l))
        .toList(growable: false);

    if (plainLines.every((l) => l.text.isEmpty)) return null;
    return LyricsData(
      lines: plainLines,
      isSynced: false,
      sourceLabel: sourceLabel,
    );
  }

  // --- Lectura ligera de ID3v2 (MP3 USLT / ULT) ---
  Future<String?> _readMp3Uslt(File file) async {
    final raf = await file.open();
    try {
      final header = await raf.read(10);
      if (header.length < 10) return null;
      if (header[0] != 0x49 || header[1] != 0x44 || header[2] != 0x33) {
        return null; // No inicia con "ID3"
      }
      final tagSize = _readSynchsafeInt(header, 6);
      // Tope de seguridad de 4 MB para evitar leer portadas enormes en gama baja
      final toRead = tagSize.clamp(0, 4 * 1024 * 1024);
      final tagBody = await raf.read(toRead);
      final full = Uint8List(10 + tagBody.length)
        ..setRange(0, 10, header)
        ..setRange(10, 10 + tagBody.length, tagBody);
      return parseId3v2Uslt(full);
    } finally {
      await raf.close();
    }
  }

  /// Extrae el texto de un frame ID3v2 `USLT` (v2.3/v2.4) o `ULT` (v2.2).
  static String? parseId3v2Uslt(Uint8List bytes) {
    if (bytes.length < 10) return null;
    if (bytes[0] != 0x49 || bytes[1] != 0x44 || bytes[2] != 0x33) return null;

    final majorVersion = bytes[3];
    final flags = bytes[5];
    final tagSize = _readSynchsafeInt(bytes, 6);
    final limit = (10 + tagSize).clamp(10, bytes.length);

    int offset = 10;
    // Saltar cabecera extendida si está presente (bit 6)
    if ((flags & 0x40) != 0 && offset + 4 <= limit) {
      final extSize = majorVersion == 4
          ? _readSynchsafeInt(bytes, offset)
          : _readBigEndianInt32(bytes, offset) + 4;
      offset += extSize;
    }

    if (majorVersion == 2) {
      // ID3v2.2: frame header de 6 bytes (3 id + 3 size)
      while (offset + 6 <= limit) {
        if (bytes[offset] == 0) break;
        final frameId = String.fromCharCodes(bytes.sublist(offset, offset + 3));
        final frameSize = (bytes[offset + 3] << 16) |
            (bytes[offset + 4] << 8) |
            bytes[offset + 5];
        offset += 6;
        if (frameSize <= 0 || offset + frameSize > limit) break;
        if (frameId == 'ULT') {
          return _decodeUsltPayload(bytes.sublist(offset, offset + frameSize));
        }
        offset += frameSize;
      }
      return null;
    }

    // ID3v2.3 / v2.4: frame header de 10 bytes (4 id + 4 size + 2 flags)
    while (offset + 10 <= limit) {
      if (bytes[offset] == 0) break;
      final frameId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final frameSize = majorVersion == 4
          ? _readSynchsafeInt(bytes, offset + 4)
          : _readBigEndianInt32(bytes, offset + 4);
      offset += 10;
      if (frameSize <= 0 || offset + frameSize > limit) break;

      if (frameId == 'USLT') {
        final decoded =
            _decodeUsltPayload(bytes.sublist(offset, offset + frameSize));
        if (decoded != null && decoded.trim().isNotEmpty) return decoded;
      }
      offset += frameSize;
    }
    return null;
  }

  static String? _decodeUsltPayload(Uint8List payload) {
    // Formato USLT: [encoding(1)] [language(3)] [descriptor + null] [lyrics]
    if (payload.length < 5) return null;
    final encoding = payload[0];
    int pos = 4; // saltar encoding (1) + idioma (3)

    if (encoding == 1 || encoding == 2) {
      // UTF-16: descriptor terminado en 0x00 0x00
      while (pos + 1 < payload.length) {
        if (payload[pos] == 0 && payload[pos + 1] == 0) {
          pos += 2;
          break;
        }
        pos += 2;
      }
      if (pos >= payload.length) return null;
      return _decodeUtf16(payload.sublist(pos), bigEndianDefault: encoding == 2);
    } else {
      // ISO-8859-1 (0) o UTF-8 (3): descriptor terminado en 0x00
      while (pos < payload.length) {
        if (payload[pos] == 0) {
          pos += 1;
          break;
        }
        pos += 1;
      }
      if (pos >= payload.length) return null;
      final textBytes = payload.sublist(pos);
      if (encoding == 3) {
        return utf8.decode(textBytes, allowMalformed: true).trim();
      }
      return latin1.decode(textBytes, allowInvalid: true).trim();
    }
  }

  // --- Lectura ligera de Vorbis Comment en FLAC ---
  Future<String?> _readFlacVorbisLyrics(File file) async {
    final raf = await file.open();
    try {
      final magic = await raf.read(4);
      if (magic.length < 4 || String.fromCharCodes(magic) != 'fLaC') {
        return null;
      }
      while (true) {
        final blockHeader = await raf.read(4);
        if (blockHeader.length < 4) break;
        final isLast = (blockHeader[0] & 0x80) != 0;
        final blockType = blockHeader[0] & 0x7F;
        final blockSize = (blockHeader[1] << 16) |
            (blockHeader[2] << 8) |
            blockHeader[3];
        if (blockType == 4 && blockSize > 0 && blockSize < 1024 * 1024) {
          final commentBytes = await raf.read(blockSize);
          return _parseVorbisCommentBlock(commentBytes);
        } else {
          await raf.setPosition(await raf.position() + blockSize);
        }
        if (isLast) break;
      }
      return null;
    } finally {
      await raf.close();
    }
  }

  // --- Lectura ligera de Vorbis Comment en OGG ---
  Future<String?> _readOggVorbisLyrics(File file) async {
    final raf = await file.open();
    try {
      final chunk = await raf.read(128 * 1024);
      const marker = [0x03, 0x76, 0x6F, 0x72, 0x62, 0x69, 0x73]; // \x03vorbis
      final idx = _indexOfBytes(chunk, marker);
      if (idx < 0) return null;
      return _parseVorbisCommentBlock(chunk.sublist(idx + marker.length));
    } finally {
      await raf.close();
    }
  }

  static String? _parseVorbisCommentBlock(Uint8List data) {
    if (data.length < 8) return null;
    int offset = 0;
    final vendorLen = _readLittleEndianInt32(data, offset);
    offset += 4 + vendorLen;
    if (offset + 4 > data.length) return null;
    final count = _readLittleEndianInt32(data, offset);
    offset += 4;
    for (int i = 0; i < count && offset + 4 <= data.length; i++) {
      final len = _readLittleEndianInt32(data, offset);
      offset += 4;
      if (len < 0 || offset + len > data.length) break;
      final entry = utf8.decode(
        data.sublist(offset, offset + len),
        allowMalformed: true,
      );
      offset += len;
      final eq = entry.indexOf('=');
      if (eq > 0) {
        final key = entry.substring(0, eq).toUpperCase();
        if (key == 'LYRICS' || key == 'UNSYNCEDLYRICS') {
          return entry.substring(eq + 1).trim();
        }
      }
    }
    return null;
  }

  // --- Lectura ligera de átomo `©lyr` en M4A/MP4 ---
  Future<String?> _readMp4Lyrics(File file) async {
    final raf = await file.open();
    try {
      final fileLen = await raf.length();
      // Buscamos la caja `moov` a nivel raíz (puede estar al inicio o al final).
      int pos = 0;
      while (pos + 8 <= fileLen) {
        await raf.setPosition(pos);
        final header = await raf.read(8);
        if (header.length < 8) break;
        int boxSize = _readBigEndianInt32(header, 0);
        final type = String.fromCharCodes(header.sublist(4, 8));
        if (boxSize == 1 && pos + 16 <= fileLen) {
          final ext = await raf.read(8);
          boxSize = _readBigEndianInt64(ext, 0);
        } else if (boxSize == 0) {
          boxSize = fileLen - pos;
        }
        if (boxSize < 8) break;

        if (type == 'moov' && boxSize <= 6 * 1024 * 1024) {
          await raf.setPosition(pos);
          final moovBytes = await raf.read(boxSize);
          return _findMp4LyricsInMoov(moovBytes);
        }
        pos += boxSize;
      }
      return null;
    } finally {
      await raf.close();
    }
  }

  static String? _findMp4LyricsInMoov(Uint8List bytes) {
    // Marcador de átomo `©lyr` = 0xA9, 'l', 'y', 'r'
    const lyrTag = [0xA9, 0x6C, 0x79, 0x72];
    final tagIdx = _indexOfBytes(bytes, lyrTag);
    if (tagIdx < 4) return null;

    final boxSize = _readBigEndianInt32(bytes, tagIdx - 4);
    final boxEnd = (tagIdx - 4 + boxSize).clamp(tagIdx + 4, bytes.length);

    // Dentro de `©lyr`, buscar sub-átomo `data` (16 bytes de cabecera: size+type+flags+reserved)
    const dataTag = [0x64, 0x61, 0x74, 0x61]; // "data"
    final dataIdx = _indexOfBytes(bytes, dataTag, start: tagIdx + 4, end: boxEnd);
    if (dataIdx < 4) return null;

    final dataSize = _readBigEndianInt32(bytes, dataIdx - 4);
    final payloadStart = dataIdx + 12; // 4 ("data") + 4 (type/flags) + 4 (locale)
    final payloadEnd = (dataIdx - 4 + dataSize).clamp(payloadStart, boxEnd);
    if (payloadEnd <= payloadStart) return null;

    return utf8
        .decode(bytes.sublist(payloadStart, payloadEnd), allowMalformed: true)
        .trim();
  }

  static String _decodeTextBestEffort(Uint8List bytes) {
    if (bytes.length >= 2) {
      if ((bytes[0] == 0xFF && bytes[1] == 0xFE) ||
          (bytes[0] == 0xFE && bytes[1] == 0xFF)) {
        return _decodeUtf16(bytes);
      }
      if (bytes.length >= 3 &&
          bytes[0] == 0xEF &&
          bytes[1] == 0xBB &&
          bytes[2] == 0xBF) {
        return utf8.decode(bytes.sublist(3), allowMalformed: true);
      }
    }
    try {
      return utf8.decode(bytes);
    } catch (_) {
      return latin1.decode(bytes, allowInvalid: true);
    }
  }

  static String _decodeUtf16(Uint8List bytes, {bool bigEndianDefault = false}) {
    if (bytes.isEmpty) return '';
    int offset = 0;
    bool bigEndian = bigEndianDefault;
    if (bytes.length >= 2) {
      if (bytes[0] == 0xFF && bytes[1] == 0xFE) {
        bigEndian = false;
        offset = 2;
      } else if (bytes[0] == 0xFE && bytes[1] == 0xFF) {
        bigEndian = true;
        offset = 2;
      }
    }
    final codeUnits = <int>[];
    for (int i = offset; i + 1 < bytes.length; i += 2) {
      final unit = bigEndian
          ? (bytes[i] << 8) | bytes[i + 1]
          : bytes[i] | (bytes[i + 1] << 8);
      if (unit != 0) codeUnits.add(unit);
    }
    return String.fromCharCodes(codeUnits).trim();
  }

  static int _readSynchsafeInt(Uint8List b, int o) {
    return ((b[o] & 0x7F) << 21) |
        ((b[o + 1] & 0x7F) << 14) |
        ((b[o + 2] & 0x7F) << 7) |
        (b[o + 3] & 0x7F);
  }

  static int _readBigEndianInt32(Uint8List b, int o) {
    return (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];
  }

  static int _readBigEndianInt64(Uint8List b, int o) {
    int val = 0;
    for (int i = 0; i < 8; i++) {
      val = (val << 8) | b[o + i];
    }
    return val;
  }

  static int _readLittleEndianInt32(Uint8List b, int o) {
    return b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24);
  }

  static int _indexOfBytes(
    Uint8List haystack,
    List<int> needle, {
    int start = 0,
    int? end,
  }) {
    final limit = (end ?? haystack.length) - needle.length;
    for (int i = start; i <= limit; i++) {
      bool match = true;
      for (int j = 0; j < needle.length; j++) {
        if (haystack[i + j] != needle[j]) {
          match = false;
          break;
        }
      }
      if (match) return i;
    }
    return -1;
  }
}
