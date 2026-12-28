import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../models/music_album.dart';
import '../../services/artwork_cache_service.dart';
import '../../services/audio_controller.dart';
import '../../services/lyrics_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/track_artwork.dart';
import '../collection_tracks_screen.dart';

class AlbumsTab extends StatelessWidget {
  const AlbumsTab({
    super.key,
    required this.albums,
    required this.audioController,
    required this.settingsService,
    required this.artworkCacheService,
    required this.lyricsService,
  });

  final List<MusicAlbum> albums;
  final AudioController audioController;
  final SettingsService settingsService;
  final ArtworkCacheService artworkCacheService;
  final LyricsService lyricsService;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = SonoraThemeExtension.of(context);

    if (albums.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.album_outlined,
                size: 52,
                color: tokens.textSecondary,
              ),
              const SizedBox(height: 12),
              Text(
                'Sin álbumes disponibles',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.fromLTRB(
        16,
        6,
        16,
        audioController.hasTrack ? 104 : 24,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemCount: albums.length,
      itemBuilder: (context, index) {
        final album = albums[index];
        return Material(
          color: tokens.surfaceCard,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CollectionTracksScreen(
                    title: album.name,
                    subtitle: album.artist,
                    tracksProvider: () => album.tracks,
                    audioController: audioController,
                    settingsService: settingsService,
                    artworkCacheService: artworkCacheService,
                    lyricsService: lyricsService,
                    artworkSongId: album.artworkSongId,
                    fallbackIcon: Icons.album_rounded,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final artSize =
                            constraints.maxWidth < constraints.maxHeight
                                ? constraints.maxWidth
                                : constraints.maxHeight;
                        return Center(
                          child: TrackArtwork(
                            id: album.artworkSongId ?? 0,
                            size: artSize,
                            borderRadius: 14,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    album.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${album.artist} · ${Formatters.pluralize(album.trackCount, 'pista', 'pistas')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        theme.textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
