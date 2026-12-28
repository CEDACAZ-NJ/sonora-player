import 'package:flutter_test/flutter_test.dart';
import 'package:sonora_player/models/scan_settings.dart';
import 'package:sonora_player/models/track.dart';
import 'package:sonora_player/services/library_service.dart';

Track _makeTrack({
  int id = 1,
  String filePath = '/storage/emulated/0/Music/song.mp3',
  int durationMs = 180000,
}) {
  final fileName = filePath.split('/').last;
  final folderPath = filePath.substring(0, filePath.lastIndexOf('/'));
  final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
  return Track(
    id: id,
    title: 'Demo',
    artist: 'Artist',
    album: 'Album',
    albumId: 10,
    uri: 'content://media/external/audio/media/$id',
    filePath: filePath,
    fileName: fileName,
    folderPath: folderPath,
    extension: ext,
    durationMs: durationMs,
    sizeBytes: 1024 * 1024,
  );
}

void main() {
  group('LibraryService filters', () {
    test('Filtro anti-WhatsApp excluye .opus, .amr, PTT- y WhatsApp Voice Notes', () {
      final defaults = ScanSettings.defaults();

      final opus = _makeTrack(filePath: '/storage/emulated/0/Music/audio.opus');
      final amr = _makeTrack(filePath: '/storage/emulated/0/Recordings/voice.amr');
      final ptt = _makeTrack(filePath: '/storage/emulated/0/Download/PTT-20260101-WA0001.mp3');
      final waFolder = _makeTrack(
        filePath: '/storage/emulated/0/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Voice Notes/202601/note.mp3',
      );
      final validSong = _makeTrack(filePath: '/storage/emulated/0/Music/Rock/track.mp3');

      expect(LibraryService.matchesFilters(opus, defaults), isFalse);
      expect(LibraryService.matchesFilters(amr, defaults), isFalse);
      expect(LibraryService.matchesFilters(ptt, defaults), isFalse);
      expect(LibraryService.matchesFilters(waFolder, defaults), isFalse);
      expect(LibraryService.matchesFilters(validSong, defaults), isTrue);
    });

    test('Oculta audios menores a 30 segundos cuando está activo', () {
      final settings = ScanSettings.defaults();
      final shortAudio = _makeTrack(durationMs: 18000);
      final normalAudio = _makeTrack(durationMs: 45000);

      expect(LibraryService.matchesFilters(shortAudio, settings), isFalse);
      expect(LibraryService.matchesFilters(normalAudio, settings), isTrue);

      final showShort = settings.copyWith(hideShortAudios: false);
      expect(LibraryService.matchesFilters(shortAudio, showShort), isTrue);
    });

    test('Respeta formatos permitidos y modos de carpeta incluir/excluir', () {
      final flacOnly = ScanSettings.defaults().copyWith(
        allowedFormats: {'flac'},
      );
      final mp3 = _makeTrack(filePath: '/storage/emulated/0/Music/a.mp3');
      final flac = _makeTrack(filePath: '/storage/emulated/0/Music/b.flac');

      expect(LibraryService.matchesFilters(mp3, flacOnly), isFalse);
      expect(LibraryService.matchesFilters(flac, flacOnly), isTrue);

      final includeMusic = ScanSettings.defaults().copyWith(
        folderFilterMode: FolderFilterMode.include,
        selectedFolders: {'/storage/emulated/0/Music'},
      );
      final downloadSong = _makeTrack(
        filePath: '/storage/emulated/0/Download/c.mp3',
      );
      expect(LibraryService.matchesFilters(mp3, includeMusic), isTrue);
      expect(LibraryService.matchesFilters(downloadSong, includeMusic), isFalse);

      final excludeDownload = ScanSettings.defaults().copyWith(
        folderFilterMode: FolderFilterMode.exclude,
        selectedFolders: {'/storage/emulated/0/Download'},
      );
      expect(LibraryService.matchesFilters(mp3, excludeDownload), isTrue);
      expect(LibraryService.matchesFilters(downloadSong, excludeDownload), isFalse);
    });
  });
}
