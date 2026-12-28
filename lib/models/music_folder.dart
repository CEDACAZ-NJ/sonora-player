import '../core/utils/formatters.dart';
import 'track.dart';

class MusicFolder {
  const MusicFolder({
    required this.path,
    required this.name,
    required this.displayPath,
    required this.tracks,
  });

  final String path;
  final String name;
  final String displayPath;
  final List<Track> tracks;

  int get trackCount => tracks.length;

  factory MusicFolder.fromTracks(String path, List<Track> tracks) {
    return MusicFolder(
      path: path,
      name: Formatters.extractFolderName(path),
      displayPath: Formatters.shortenStoragePath(path),
      tracks: tracks,
    );
  }
}
