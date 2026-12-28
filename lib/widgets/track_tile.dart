import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/track.dart';
import '../services/audio_controller.dart';
import '../services/settings_service.dart';
import 'playlist_sheets.dart';
import 'track_artwork.dart';

class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.isActive,
    required this.isPlaying,
    required this.onTap,
    required this.audioController,
    required this.settingsService,
    this.onRemoveFromPlaylist,
  });

  final Track track;
  final bool isActive;
  final bool isPlaying;
  final VoidCallback onTap;
  final AudioController audioController;
  final SettingsService settingsService;
  final VoidCallback? onRemoveFromPlaylist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeBg =
        isDark ? SonoraColors.accentSoftDark : SonoraColors.accentSoftLight;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      child: Material(
        color: isActive ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    TrackArtwork(
                      id: track.id,
                      size: 50,
                      borderRadius: 13,
                    ),
                    if (isActive)
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.36),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          isPlaying
                              ? Icons.graphic_eq_rounded
                              : Icons.pause_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: isActive
                              ? SonoraColors.accent
                              : theme.colorScheme.onSurface,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${track.artist} · ${Formatters.duration(track.duration)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showTrackOptions(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showTrackOptions(BuildContext context) {
    final theme = Theme.of(context);
    final isFav = settingsService.isFavorite(track.id);

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Row(
                    children: [
                      TrackArtwork(id: track.id, size: 46, borderRadius: 12),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              '${track.artist} · ${track.extension.toUpperCase()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.queue_play_next_rounded),
                  title: const Text('Reproducir a continuación'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    audioController.playNext(track);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Añadida como siguiente canción'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFav ? SonoraColors.accent : null,
                  ),
                  title: Text(
                    isFav ? 'Quitar de Favoritas' : 'Añadir a Favoritas',
                  ),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    settingsService.toggleFavorite(track.id);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_add_rounded),
                  title: const Text('Añadir a lista de reproducción'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    showAddToPlaylistSheet(
                      context,
                      settingsService: settingsService,
                      track: track,
                    );
                  },
                ),
                if (onRemoveFromPlaylist != null)
                  ListTile(
                    leading: const Icon(Icons.playlist_remove_rounded),
                    title: const Text('Quitar de esta lista'),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      onRemoveFromPlaylist!();
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('Información del archivo'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _showTrackDetails(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTrackDetails(BuildContext context) {
    final sizeMb = (track.sizeBytes / (1024 * 1024)).toStringAsFixed(2);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Detalles del audio'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow(label: 'Título', value: track.title),
            _DetailRow(label: 'Artista', value: track.artist),
            _DetailRow(label: 'Álbum', value: track.album),
            _DetailRow(
              label: 'Duración',
              value: Formatters.duration(track.duration),
            ),
            _DetailRow(
              label: 'Formato',
              value: track.extension.toUpperCase(),
            ),
            _DetailRow(label: 'Tamaño', value: '$sizeMb MB'),
            _DetailRow(
              label: 'Ubicación',
              value: Formatters.shortenStoragePath(track.folderPath),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 2),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
