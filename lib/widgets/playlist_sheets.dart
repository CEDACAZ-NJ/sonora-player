import 'package:flutter/material.dart';

import '../core/utils/formatters.dart';
import '../models/track.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

Future<void> showCreatePlaylistDialog(
  BuildContext context, {
  required SettingsService settingsService,
  int? initialTrackId,
}) async {
  final controller = TextEditingController();
  final created = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Nueva lista'),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          hintText: 'Ej. Para entrenar, Nocturna...',
        ),
        onSubmitted: (value) => Navigator.pop(ctx, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: const Text('Crear'),
        ),
      ],
    ),
  );
  controller.dispose();

  if (created != null && created.trim().isNotEmpty) {
    await settingsService.createPlaylist(
      created.trim(),
      initialTrackId: initialTrackId,
    );
  }
}

Future<void> showRenamePlaylistDialog(
  BuildContext context, {
  required SettingsService settingsService,
  required String playlistId,
  required String currentName,
}) async {
  final controller = TextEditingController(text: currentName);
  final renamed = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Renombrar lista'),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Nombre de la lista'),
        onSubmitted: (value) => Navigator.pop(ctx, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: const Text('Guardar'),
        ),
      ],
    ),
  );
  controller.dispose();

  if (renamed != null && renamed.trim().isNotEmpty) {
    await settingsService.renamePlaylist(playlistId, renamed.trim());
  }
}

Future<void> showAddToPlaylistSheet(
  BuildContext context, {
  required SettingsService settingsService,
  required Track track,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetCtx) {
      return SafeArea(
        child: ListenableBuilder(
          listenable: settingsService,
          builder: (context, _) {
            final theme = Theme.of(context);
            final tokens = SonoraThemeExtension.of(context);
            final playlists = settingsService.playlists;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Añadir a lista',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            Navigator.pop(sheetCtx);
                            await showCreatePlaylistDialog(
                              context,
                              settingsService: settingsService,
                              initialTrackId: track.id,
                            );
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Nueva'),
                        ),
                      ],
                    ),
                  ),
                  if (playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      child: Text(
                        'Aún no tienes listas personalizadas. Crea una nueva para organizar tu música.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: playlists.length,
                        itemBuilder: (context, index) {
                          final pl = playlists[index];
                          final alreadyAdded = pl.trackIds.contains(track.id);
                          return ListTile(
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: tokens.accentSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.queue_music_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            title: Text(pl.name),
                            subtitle: Text(
                              Formatters.pluralize(
                                pl.trackIds.length,
                                'canción',
                                'canciones',
                              ),
                            ),
                            trailing: alreadyAdded
                                ? Icon(
                                    Icons.check_rounded,
                                    color: theme.colorScheme.primary,
                                  )
                                : null,
                            onTap: () async {
                              await settingsService.addTrackToPlaylist(
                                pl.id,
                                track.id,
                              );
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Añadida a "${pl.name}"'),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}
