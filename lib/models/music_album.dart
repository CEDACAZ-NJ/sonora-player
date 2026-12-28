import 'track.dart';

class MusicAlbum {
  const MusicAlbum({
    required this.key,
    required this.albumId,
    required this.name,
    required this.artist,
    required this.tracks,
  });

  final String key;
  final int? albumId;
  final String name;
  final String artist;
  final List<Track> tracks;

  int get trackCount => tracks.length;

  int? get artworkSongId => tracks.isNotEmpty ? tracks.first.id : null;
}
