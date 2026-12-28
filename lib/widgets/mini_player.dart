import 'package:flutter/material.dart';

import '../services/artwork_cache_service.dart';
import '../services/audio_controller.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'artwork_backdrop.dart';
import 'track_artwork.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.audioController,
    required this.settingsService,
    required this.artworkCacheService,
    required this.onExpand,
  });

  final AudioController audioController;
  final SettingsService settingsService;
  final ArtworkCacheService artworkCacheService;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        audioController,
        settingsService,
        artworkCacheService,
      ]),
      builder: (context, _) {
        final track = audioController.currentTrack;
        if (track == null) return const SizedBox.shrink();

        final baseTheme = Theme.of(context);
        final useArtColors =
            settingsService.settings.artworkDynamicColorsEnabled;

        if (useArtColors) {
          artworkCacheService.warmTrack(track, baseTheme.brightness);
        }

        final artFile =
            useArtColors ? artworkCacheService.peekArtworkFile(track) : null;
        final artScheme = useArtColors
            ? artworkCacheService.peekColorScheme(track, baseTheme.brightness)
            : null;

        final effectiveTheme =
            SonoraTheme.applyArtworkAccent(baseTheme, artScheme);
        final tokens = SonoraThemeExtension.of(context);
        final accentColor = effectiveTheme.colorScheme.primary;
        final isDark = baseTheme.brightness == Brightness.dark;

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
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                decoration: BoxDecoration(
                  color: tokens.surfaceCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: artScheme != null
                        ? accentColor.withValues(alpha: 0.28)
                        : tokens.borderSubtle,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.32 : 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ArtworkBackdrop(
                        artworkFile: artFile,
                        enabled: useArtColors,
                        compact: true,
                      ),
                    ),
                    Column(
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
                                      style: baseTheme.textTheme.bodyLarge
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      track.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: baseTheme.textTheme.bodyMedium,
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
                                  color: accentColor,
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
                                  color: tokens.textPrimary,
                                ),
                                tooltip: 'Siguiente',
                              ),
                            ],
                          ),
                        ),
                        StreamBuilder<Duration>(
                          stream: audioController.positionStream,
                          initialData: audioController.position,
                          builder: (context, snapshot) {
                            final posMs =
                                (snapshot.data ?? Duration.zero).inMilliseconds;
                            final durMs =
                                audioController.duration.inMilliseconds;
                            final progress = durMs > 0
                                ? (posMs / durMs).clamp(0.0, 1.0)
                                : 0.0;
                            return LinearProgressIndicator(
                              value: progress,
                              minHeight: 3.0,
                              backgroundColor:
                                  tokens.borderSubtle.withValues(alpha: 0.45),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(accentColor),
                            );
                          },
                        ),
                      ],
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
