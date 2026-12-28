import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../services/audio_controller.dart';
import '../services/settings_service.dart';
import 'track_artwork.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.audioController,
    required this.settingsService,
    required this.onExpand,
  });

  final AudioController audioController;
  final SettingsService settingsService;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: audioController,
      builder: (context, _) {
        final track = audioController.currentTrack;
        if (track == null) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final cardColor =
            isDark ? SonoraColors.darkCard : SonoraColors.lightCard;
        final borderColor =
            isDark ? SonoraColors.darkDivider : SonoraColors.lightDivider;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: GestureDetector(
              onTap: onExpand,
              onVerticalDragEnd: (details) {
                if ((details.primaryVelocity ?? 0) < -180) {
                  onExpand();
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.07),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
                      child: Row(
                        children: [
                          Hero(
                            tag: 'sonora_artwork_${track.id}',
                            child: TrackArtwork(
                              id: track.id,
                              size: 46,
                              borderRadius: 13,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: audioController.togglePlayPause,
                            icon: Icon(
                              audioController.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 28,
                              color: SonoraColors.accent,
                            ),
                            tooltip: audioController.isPlaying
                                ? 'Pausar'
                                : 'Reproducir',
                          ),
                          IconButton(
                            onPressed: audioController.next,
                            icon: Icon(
                              Icons.skip_next_rounded,
                              size: 26,
                              color: theme.colorScheme.onSurface,
                            ),
                            tooltip: 'Siguiente',
                          ),
                        ],
                      ),
                    ),
                    // Barra de progreso ultrafina en la base del mini-reproductor
                    StreamBuilder<Duration>(
                      stream: audioController.positionStream,
                      initialData: audioController.position,
                      builder: (context, snapshot) {
                        final posMs = (snapshot.data ?? Duration.zero).inMilliseconds;
                        final durMs = audioController.duration.inMilliseconds;
                        final progress =
                            durMs > 0 ? (posMs / durMs).clamp(0.0, 1.0) : 0.0;
                        return LinearProgressIndicator(
                          value: progress,
                          minHeight: 2.8,
                          backgroundColor: borderColor.withValues(alpha: 0.5),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            SonoraColors.accent,
                          ),
                        );
                      },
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
