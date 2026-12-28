import 'package:on_audio_query/on_audio_query.dart';

import '../core/utils/formatters.dart';

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumId,
    required this.uri,
    required this.filePath,
    required this.fileName,
    required this.folderPath,
    required this.extension,
    required this.durationMs,
    required this.sizeBytes,
  });

  final int id;
  final String title;
  final String artist;
  final String album;
  final int? albumId;
  final String uri;
  final String filePath;
  final String fileName;
  final String folderPath;
  final String extension;
  final int durationMs;
  final int sizeBytes;

  Duration get duration => Duration(milliseconds: durationMs);

  Uri? get artUri => albumId != null
      ? Uri.parse('content://media/external/audio/albumart/$albumId')
      : null;

  factory Track.fromSongModel(SongModel song) {
    final path = song.data;
    final fileName = Formatters.extractFileName(path);
    final rawArtist = (song.artist ?? '').trim();
    final rawAlbum = (song.album ?? '').trim();
    final rawTitle = song.title.trim();

    return Track(
      id: song.id,
      title: rawTitle.isEmpty ? fileName : rawTitle,
      artist: (rawArtist.isEmpty || rawArtist == '<unknown>')
          ? 'Artista desconocido'
          : rawArtist,
      album: (rawAlbum.isEmpty || rawAlbum == '<unknown>')
          ? 'Álbum desconocido'
          : rawAlbum,
      albumId: song.albumId,
      uri: (song.uri != null && song.uri!.isNotEmpty) ? song.uri! : path,
      filePath: path,
      fileName: fileName,
      folderPath: Formatters.extractFolderPath(path),
      extension: Formatters.extractExtension(path),
      durationMs: song.duration ?? 0,
      sizeBytes: song.size,
    );
  }
}
