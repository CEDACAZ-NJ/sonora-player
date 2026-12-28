import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../models/user_playlist.dart';
import '../../services/artwork_cache_service.dart';
import '../../services/audio_controller.dart';
import '../../services/library_service.dart';
import '../../services/lyrics_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/playlist_sheets.dart';
import '../collection_tracks_screen.dart';

class PlaylistsTab extends StatelessWidget {
  const PlaylistsTab({
    super.key,
    required this.playlists,
    required this.libraryService,
    required this.audioController,
    required this.settingsService,
    required this.artworkCacheService,
    required this.lyricsService,
  });

  final List<UserPlaylist> playlists;
  final LibraryService libraryService;
  final AudioController audioController;
  final SettingsService settingsService;
  final ArtworkCacheService artworkCacheService;
  final LyricsService lyricsService;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = SonoraThemeExtension.of(context);
    final accent = theme.colorScheme.primary;
    final favorites = libraryService.favoriteTracks;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        6,
        16,
        audioController.hasTrack ? 104 : 24,
      ),
      children: [
        // Lista integrada de Favoritas
        Material(
          color: tokens.surfaceCard,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CollectionTracksScreen(
                    title: 'Favoritas',
                    subtitle: 'Tus canciones marcadas',
                    tracksProvider: () => libraryService.favoriteTracks,
                    audioController: audioController,
                    settingsService: settingsService,
                    artworkCacheService: artworkCacheService,
                    lyricsService: lyricsService,
                    fallbackIcon: Icons.favorite_rounded,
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
                      color: accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.favorite_rounded,
                      color: theme.colorScheme.onPrimary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Favoritas', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 3),
                        Text(
                          Formatters.pluralize(
                            favorites.length,
                            'canción',
                            'canciones',
                          ),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: tokens.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: Text(
                'TUS LISTAS',
                style: theme.textTheme.labelMedium?.copyWith(
                  letterSpacing: 0.9,
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => showCreatePlaylistDialog(
                context,
                settingsService: settingsService,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Crear lista'),
            ),
          ],
        ),

        const SizedBox(height: 4),

        if (playlists.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: tokens.surfaceCard,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.queue_music_rounded,
                  size: 40,
                  color: tokens.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  'Crea tu primera lista de reproducción',
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'También puedes añadir canciones desde el menú de tres puntos de cualquier pista.',
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...playlists.map((playlist) {
            final resolved = libraryService.resolvePlaylistTracks(playlist);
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
                          title: playlist.name,
                          subtitle: 'Lista personalizada',
                          playlistId: playlist.id,
                          tracksProvider: () {
                            final latest = settingsService.playlists
                                .where((p) => p.id == playlist.id)
                                .firstOrNull;
                            if (latest == null) return const [];
                            return libraryService.resolvePlaylistTracks(latest);
                          },
                          audioController: audioController,
                          settingsService: settingsService,
                          artworkCacheService: artworkCacheService,
                          lyricsService: lyricsService,
                          artworkSongId:
                              resolved.isNotEmpty ? resolved.first.id : null,
                          fallbackIcon: Icons.queue_music_rounded,
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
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
                            Icons.queue_music_rounded,
                            color: accent,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                playlist.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                Formatters.pluralize(
                                  resolved.length,
                                  'canción',
                                  'canciones',
                                ),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'rename') {
                              await showRenamePlaylistDialog(
                                context,
                                settingsService: settingsService,
                                playlistId: playlist.id,
                                currentName: playlist.name,
                              );
                            } else if (action == 'delete') {
                              await settingsService.deletePlaylist(playlist.id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text('Renombrar'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Eliminar lista'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
