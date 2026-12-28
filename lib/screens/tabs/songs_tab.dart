import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/track.dart';
import '../../services/audio_controller.dart';
import '../../services/settings_service.dart';
import '../../widgets/track_tile.dart';

class SongsTab extends StatelessWidget {
  const SongsTab({
    super.key,
    required this.tracks,
    required this.audioController,
    required this.settingsService,
    required this.onRefresh,
  });

  final List<Track> tracks;
  final AudioController audioController;
  final SettingsService settingsService;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (tracks.isEmpty) {
      return RefreshIndicator(
        color: SonoraColors.accent,
        onRefresh: onRefresh,
        child: ListView(
          children: [
            const SizedBox(height: 110),
            Icon(
              Icons.music_off_rounded,
              size: 54,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                'No se encontraron canciones',
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Text(
                'Revisa tus filtros de carpetas o formatos en Ajustes, o desliza hacia abajo para re-escanear.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }

    final currentTrackId = audioController.currentTrack?.id;

    return RefreshIndicator(
      color: SonoraColors.accent,
      onRefresh: onRefresh,
      child: ListView.builder(
        padding: EdgeInsets.only(
          top: 4,
          bottom: audioController.hasTrack ? 104 : 24,
        ),
        itemCount: tracks.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => audioController.playTracks(
                        tracks,
                        shuffle: true,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? SonoraColors.darkCard
                              : SonoraColors.lightCard,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: const BoxDecoration(
                                color: SonoraColors.accent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.shuffle_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                'Reproducción aleatoria',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              Formatters.pluralize(
                                tracks.length,
                                'pista',
                                'pistas',
                              ),
                              style: theme.textTheme.labelMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final track = tracks[index - 1];
          return TrackTile(
            track: track,
            isActive: track.id == currentTrackId,
            isPlaying: audioController.isPlaying,
            audioController: audioController,
            settingsService: settingsService,
            onTap: () => audioController.playTracks(
              tracks,
              initialIndex: index - 1,
            ),
          );
        },
      ),
    );
  }
}
