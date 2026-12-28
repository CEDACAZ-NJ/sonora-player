import 'dart:collection';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path_provider/path_provider.dart';

import '../models/track.dart';

/// Cachea portadas reducidas en disco (para notificaciones/pantalla de bloqueo y
/// fondo difuminado ligero) y extrae [ColorScheme] dominantes en memoria con LRU.
class ArtworkCacheService extends ChangeNotifier {
  static const int _maxMemoryEntries = 24;

  final OnAudioQuery _audioQuery = OnAudioQuery();
  final LinkedHashMap<String, File?> _fileCache = LinkedHashMap();
  final LinkedHashMap<String, ColorScheme?> _schemeCache = LinkedHashMap();
  final Map<String, Future<File?>> _inFlightFiles = {};
  final Map<String, Future<ColorScheme?>> _inFlightSchemes = {};

  Directory? _artDir;

  String _keyForTrack(Track track) {
    if (track.albumId != null && track.albumId! > 0) {
      return 'album_${track.albumId}';
    }
    return 'track_${track.id}';
  }

  String _schemeKey(Track track, Brightness brightness) {
    return '${_keyForTrack(track)}_${brightness.name}';
  }

  Future<Directory?> _ensureArtDir() async {
    if (_artDir != null) return _artDir;
    try {
      final temp = await getTemporaryDirectory();
      final dir = Directory('${temp.path}/sonora_art');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _artDir = dir;
      return dir;
    } catch (_) {
      return null;
    }
  }

  File? peekArtworkFile(Track track) {
    final key = _keyForTrack(track);
    if (!_fileCache.containsKey(key)) return null;
    final val = _fileCache.remove(key);
    _fileCache[key] = val;
    return val;
  }

  ColorScheme? peekColorScheme(Track track, Brightness brightness) {
    final key = _schemeKey(track, brightness);
    if (!_schemeCache.containsKey(key)) return null;
    final val = _schemeCache.remove(key);
    _schemeCache[key] = val;
    return val;
  }

  Future<File?> getArtworkFile(Track track) {
    final key = _keyForTrack(track);
    if (_fileCache.containsKey(key)) {
      return Future.value(peekArtworkFile(track));
    }
    return _inFlightFiles.putIfAbsent(key, () async {
      try {
        final dir = await _ensureArtDir();
        if (dir == null) return null;

        final target = File('${dir.path}/$key.jpg');
        if (await target.exists() && await target.length() > 64) {
          _putFileCache(key, target);
          notifyListeners();
          return target;
        }

        final bytes = await _audioQuery.queryArtwork(
          track.id,
          ArtworkType.AUDIO,
          format: ArtworkFormat.JPEG,
          size: 320,
          quality: 75,
        );

        if (bytes == null || bytes.length < 64) {
          _putFileCache(key, null);
          return null;
        }

        await target.writeAsBytes(bytes, flush: false);
        _putFileCache(key, target);
        notifyListeners();
        return target;
      } catch (_) {
        _putFileCache(key, null);
        return null;
      } finally {
        _inFlightFiles.remove(key);
      }
    });
  }

  Future<ColorScheme?> getColorScheme(Track track, Brightness brightness) {
    final sKey = _schemeKey(track, brightness);
    if (_schemeCache.containsKey(sKey)) {
      return Future.value(peekColorScheme(track, brightness));
    }
    return _inFlightSchemes.putIfAbsent(sKey, () async {
      try {
        final file = await getArtworkFile(track);
        if (file == null || !await file.exists()) {
          _putSchemeCache(sKey, null);
          return null;
        }

        // Downsampling agresivo a 64x64 para extracción instantánea en gama baja/media.
        final provider = ResizeImage(
          FileImage(file),
          width: 64,
          height: 64,
        );
        final scheme = await ColorScheme.fromImageProvider(
          provider: provider,
          brightness: brightness,
        );
        _putSchemeCache(sKey, scheme);
        notifyListeners();
        return scheme;
      } catch (_) {
        _putSchemeCache(sKey, null);
        return null;
      } finally {
        _inFlightSchemes.remove(sKey);
      }
    });
  }

  /// Precarga ligera de portada y paleta sin bloquear el hilo de interfaz.
  void warmTrack(Track track, Brightness brightness) {
    getColorScheme(track, brightness);
  }

  void _putFileCache(String key, File? file) {
    _fileCache.remove(key);
    _fileCache[key] = file;
    while (_fileCache.length > _maxMemoryEntries) {
      _fileCache.remove(_fileCache.keys.first);
    }
  }

  void _putSchemeCache(String key, ColorScheme? scheme) {
    _schemeCache.remove(key);
    _schemeCache[key] = scheme;
    while (_schemeCache.length > _maxMemoryEntries * 2) {
      _schemeCache.remove(_schemeCache.keys.first);
    }
  }
}
