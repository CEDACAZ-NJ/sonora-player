import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/track.dart';
import '../services/audio_controller.dart';
import '../services/settings_service.dart';
import '../widgets/mini_player.dart';
import '../widgets/track_artwork.dart';
import '../widgets/track_tile.dart';
import 'now_playing_screen.dart';

class CollectionTracksScreen extends StatelessWidget {
  const CollectionTracksScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tracksProvider,
    required this.audioController,
    required this.settingsService,
    this.artworkSongId,
    this.fallbackIcon = Icons.folder_rounded,
    this.playlistId,
  });

  final String title;
  final String subtitle;
  final List<Track> Function() tracksProvider;
  final AudioController audioController;
  final SettingsService settingsService;
  final int? artworkSongId;
  final IconData fallbackIcon;
  final String? playlistId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: Listenable.merge([audioController, settingsService]),
      builder: (context, _) {
        final tracks = tracksProvider();
        final currentTrackId = audioController.currentTrack?.id;

        return Scaffold(
          appBar: AppBar(
            title: Text(title),
          ),
          body: Stack(
            children: [
              if (tracks.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          fallbackIcon,
                          size: 52,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No hay canciones aquí todavía',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.builder(
                  padding: EdgeInsets.only(
                    top: 8,
                    bottom: audioController.hasTrack ? 102 : 24,
                  ),
                  itemCount: tracks.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? SonoraColors.darkCard
                                : SonoraColors.lightCard,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  if (artworkSongId != null)
                                    TrackArtwork(
                                      id: artworkSongId!,
                                      size: 64,
                                      borderRadius: 16,
                                    )
                                  else
                                    Container(
                                      width: 64,
                                      height: 64,
                                      decoration: BoxDecoration(
                                        color: SonoraColors.accent
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Icon(
                                        fallbackIcon,
                                        color: SonoraColors.accent,
                                        size: 30,
                                      ),
                                    ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleLarge,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$subtitle · ${Formatters.pluralize(tracks.length, 'canción', 'canciones')}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: () => audioController
                                          .playTracks(tracks, shuffle: false),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: SonoraColors.accent,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      icon: const Icon(Icons.play_arrow_rounded),
                                      label: const Text('Reproducir'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => audioController
                                          .playTracks(tracks, shuffle: true),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      icon: const Icon(Icons.shuffle_rounded),
                                      label: const Text('Aleatorio'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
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
                      onRemoveFromPlaylist: playlistId != null
                          ? () => settingsService.removeTrackFromPlaylist(
                                playlistId!,
                                track.id,
                              )
                          : null,
                      onTap: () => audioController.playTracks(
                        tracks,
                        initialIndex: index - 1,
                      ),
                    );
                  },
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: MiniPlayer(
                  audioController: audioController,
                  settingsService: settingsService,
                  onExpand: () => NowPlayingScreen.open(
                    context,
                    audioController: audioController,
                    settingsService: settingsService,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
