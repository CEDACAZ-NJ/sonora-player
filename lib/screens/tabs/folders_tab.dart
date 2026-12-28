import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../models/music_folder.dart';
import '../../services/artwork_cache_service.dart';
import '../../services/audio_controller.dart';
import '../../services/lyrics_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../collection_tracks_screen.dart';

class FoldersTab extends StatelessWidget {
  const FoldersTab({
    super.key,
    required this.folders,
    required this.audioController,
    required this.settingsService,
    required this.artworkCacheService,
    required this.lyricsService,
  });

  final List<MusicFolder> folders;
  final AudioController audioController;
  final SettingsService settingsService;
  final ArtworkCacheService artworkCacheService;
  final LyricsService lyricsService;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = SonoraThemeExtension.of(context);

    if (folders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.folder_off_outlined,
                size: 52,
                color: tokens.textSecondary,
              ),
              const SizedBox(height: 12),
              Text(
                'Sin carpetas visibles',
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        16,
        6,
        16,
        audioController.hasTrack ? 104 : 24,
      ),
      itemCount: folders.length,
      itemBuilder: (context, index) {
        final folder = folders[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: tokens.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CollectionTracksScreen(
                      title: folder.name,
                      subtitle: folder.displayPath,
                      tracksProvider: () => folder.tracks,
                      audioController: audioController,
                      settingsService: settingsService,
                      artworkCacheService: artworkCacheService,
                      lyricsService: lyricsService,
                      fallbackIcon: Icons.folder_rounded,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: tokens.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.folder_rounded,
                        color: theme.colorScheme.primary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            folder.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            folder.displayPath,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfacePill,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        Formatters.pluralize(
                          folder.trackCount,
                          'pista',
                          'pistas',
                        ),
                        style: theme.textTheme.labelMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
