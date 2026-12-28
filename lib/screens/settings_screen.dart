import 'package:flutter/material.dart';

import '../core/utils/formatters.dart';
import '../models/now_playing_style.dart';
import '../models/scan_settings.dart';
import '../services/audio_controller.dart';
import '../services/library_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'equalizer_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settingsService,
    required this.libraryService,
    required this.audioController,
    required this.supportsDynamicSystemColor,
  });

  final SettingsService settingsService;
  final LibraryService libraryService;
  final AudioController audioController;
  final bool supportsDynamicSystemColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final onAccent = theme.colorScheme.onPrimary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          settingsService,
          libraryService,
          audioController,
        ]),
        builder: (context, _) {
          final settings = settingsService.settings;
          final discoveredFolders = libraryService.discoveredFolders;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // 1. Apariencia y tema centralizado
              const _SectionTitle('Apariencia y temas'),
              _SettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Modo de tema',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<ThemeMode>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment(
                                  value: ThemeMode.system,
                                  icon: Icon(Icons.brightness_auto_rounded,
                                      size: 18),
                                  label: Text('Sistema'),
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
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      value: settings.useDynamicSystemColor,
                      onChanged: settingsService.setUseDynamicSystemColor,
                      title: const Text('Colores del sistema (Material You)'),
                      subtitle: Text(
                        supportsDynamicSystemColor
                            ? 'Adapta la app a la paleta dinámica de tu Android.'
                            : 'Si el dispositivo no admite Material You, usa la paleta seleccionada abajo.',
                      ),
                    ),
                    if (!settings.useDynamicSystemColor ||
                        !supportsDynamicSystemColor) ...[
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Paleta de color',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: SonoraPalette.values.map((pal) {
                                final selected = settings.palette == pal;
                                return ChoiceChip(
                                  avatar: CircleAvatar(
                                    radius: 7,
                                    backgroundColor: pal.previewColor,
                                  ),
                                  label: Text(pal.label),
                                  selected: selected,
                                  selectedColor: accent,
                                  labelStyle: TextStyle(
                                    color: selected ? onAccent : null,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  onSelected: (_) =>
                                      settingsService.setPalette(pal),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      value: settings.artworkDynamicColorsEnabled,
                      onChanged:
                          settingsService.setArtworkDynamicColorsEnabled,
                      title: const Text(
                        'Colores dinámicos de la carátula y fondo difuminado',
                      ),
                      subtitle: const Text(
                        'Extrae tonos de la portada actual y aplica un difuminado ligero al reproductor y mini-reproductor.',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 2. Reproductor y sonido (Estilo, Ecualizador, Crossfade)
              const _SectionTitle('Reproductor y sonido'),
              _SettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vista de "Reproduciendo ahora"',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: NowPlayingStyle.values.map((style) {
                              final selected =
                                  settings.nowPlayingStyle == style;
                              return ChoiceChip(
                                label: Text(style.label),
                                selected: selected,
                                selectedColor: accent,
                                labelStyle: TextStyle(
                                  color: selected ? onAccent : null,
                                  fontWeight: FontWeight.w600,
                                ),
                                onSelected: (_) =>
                                    settingsService.setNowPlayingStyle(style),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: Icon(Icons.equalizer_rounded, color: accent),
                      title: const Text('Ecualizador de 5 bandas'),
                      subtitle: Text(
                        audioController.eqEnabled
                            ? 'Activado · ${audioController.eqPreset.label}'
                            : 'Desactivado',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => EqualizerScreen(
                              audioController: audioController,
                            ),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Fusión de canciones (Crossfade)',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                              Text(
                                settings.crossfadeSeconds == 0
                                    ? 'Desactivado'
                                    : '${settings.crossfadeSeconds} s',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: settings.crossfadeSeconds > 0
                                      ? accent
                                      : null,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Mezcla suavemente el final de una pista con el inicio de la siguiente.',
                            style: theme.textTheme.bodyMedium,
                          ),
                          Slider(
                            value: settings.crossfadeSeconds.toDouble(),
                            min: 0,
                            max: ScanSettings.maxCrossfadeSeconds.toDouble(),
                            divisions: ScanSettings.maxCrossfadeSeconds,
                            label: settings.crossfadeSeconds == 0
                                ? 'Desactivado'
                                : '${settings.crossfadeSeconds} s',
                            onChanged: (v) =>
                                settingsService.setCrossfadeSeconds(v.round()),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 3. Filtro anti-WhatsApp y limpieza
              const _SectionTitle('Filtro anti-WhatsApp y limpieza'),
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

              // 4. Formatos permitidos
              const _SectionTitle('Formatos de audio permitidos'),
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
                            selectedColor: accent,
                            checkmarkColor: onAccent,
                            labelStyle: TextStyle(
                              color: active ? onAccent : null,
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

              // 5. Carpetas
              const _SectionTitle('Carpetas de música'),
              _SettingsCard(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<FolderFilterMode>(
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
                            activeColor: accent,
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

              // 6. Escáner
              const _SectionTitle('Escáner de biblioteca'),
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
                          icon: libraryService.isScanning
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: onAccent,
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
              color: Theme.of(context).colorScheme.primary,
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
    final tokens = SonoraThemeExtension.of(context);
    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceCard,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
