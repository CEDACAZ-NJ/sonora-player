import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';
import '../models/scan_settings.dart';
import '../services/library_service.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settingsService,
    required this.libraryService,
  });

  final SettingsService settingsService;
  final LibraryService libraryService;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes y escáner'),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([settingsService, libraryService]),
        builder: (context, _) {
          final settings = settingsService.settings;
          final discoveredFolders = libraryService.discoveredFolders;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // 1. Apariencia
              _SectionTitle('Apariencia'),
              _SettingsCard(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tema de la interfaz', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 12),
                      SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_rounded, size: 18),
                            label: Text('Auto'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_rounded, size: 18),
                            label: Text('Claro'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_rounded, size: 18),
                            label: Text('Oscuro'),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (set) {
                          if (set.isNotEmpty) {
                            settingsService.setThemeMode(set.first);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // 2. Filtro anti-WhatsApp y duración
              _SectionTitle('Filtro anti-WhatsApp y limpieza'),
              _SettingsCard(
                child: Column(
                  children: [
                    SwitchListTile(
                      value: settings.antiWhatsAppEnabled,
                      onChanged: settingsService.setAntiWhatsAppEnabled,
                      title: const Text('Filtro anti-WhatsApp'),
                      subtitle: const Text(
                        'Excluye notas de voz (.opus, .amr, archivos PTT- y carpeta WhatsApp Voice Notes).',
                      ),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      value: settings.hideShortAudios,
                      onChanged: settingsService.setHideShortAudios,
                      title: const Text('Ocultar audios cortos (< 30 s)'),
                      subtitle: const Text(
                        'Evita tonos de notificación, efectos y grabaciones breves.',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 3. Formatos de audio permitidos
              _SectionTitle('Formatos de audio permitidos'),
              _SettingsCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Elige qué extensiones mostrar en tu biblioteca:',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: ScanSettings.supportedFormats.map((fmt) {
                          final active = settings.allowedFormats.contains(fmt);
                          return FilterChip(
                            label: Text(fmt.toUpperCase()),
                            selected: active,
                            selectedColor: SonoraColors.accent,
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: active ? Colors.white : null,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                settingsService.toggleFormat(fmt),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // 4. Selector de carpetas
              _SectionTitle('Carpetas de música'),
              _SettingsCard(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SegmentedButton<FolderFilterMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: FolderFilterMode.exclude,
                            label: Text('Excluir marcadas'),
                          ),
                          ButtonSegment(
                            value: FolderFilterMode.include,
                            label: Text('Solo incluir marcadas'),
                          ),
                        ],
                        selected: {settings.folderFilterMode},
                        onSelectionChanged: (set) {
                          if (set.isNotEmpty) {
                            settingsService.setFolderFilterMode(set.first);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              settings.folderFilterMode ==
                                      FolderFilterMode.exclude
                                  ? 'Marca las carpetas que NO quieres ver.'
                                  : 'Marca únicamente las carpetas que SÍ quieres incluir (sin selección se muestran todas).',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          if (settings.selectedFolders.isNotEmpty)
                            TextButton(
                              onPressed: settingsService.clearFolderSelection,
                              child: const Text('Limpiar'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (discoveredFolders.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'No se encontraron carpetas de audio todavía.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        )
                      else
                        ...discoveredFolders.map((folder) {
                          final isSelected =
                              settings.selectedFolders.contains(folder.path);
                          return CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: isSelected,
                            activeColor: SonoraColors.accent,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              folder.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${folder.displayPath} · ${Formatters.pluralize(folder.trackCount, 'pista', 'pistas')}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onChanged: (_) => settingsService
                                .toggleFolderSelection(folder.path),
                          );
                        }),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // 5. Estado y re-escaneo
              _SectionTitle('Escáner de biblioteca'),
              _SettingsCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${libraryService.tracks.length} canciones visibles de ${libraryService.totalRawCount} archivos detectados',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Los filtros se aplican al instante sin consumir batería.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: libraryService.isScanning
                              ? null
                              : () async {
                                  await libraryService.scanLibrary();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Escaneo completado: ${libraryService.tracks.length} canciones',
                                        ),
                                      ),
                                    );
                                  }
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: SonoraColors.accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: libraryService.isScanning
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded),
                          label: Text(
                            libraryService.isScanning
                                ? 'Escaneando...'
                                : 'Re-escanear dispositivo',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: SonoraColors.accent,
              letterSpacing: 0.9,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? SonoraColors.darkCard : SonoraColors.lightCard,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
