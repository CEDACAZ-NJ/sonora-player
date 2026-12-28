import 'package:flutter/material.dart';

import '../models/equalizer_models.dart';
import '../services/audio_controller.dart';
import '../theme/app_theme.dart';

class EqualizerScreen extends StatelessWidget {
  const EqualizerScreen({
    super.key,
    required this.audioController,
  });

  final AudioController audioController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = SonoraThemeExtension.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ecualizador'),
        actions: [
          TextButton(
            onPressed: () =>
                audioController.applyEqualizerPreset(EqualizerPreset.flat),
            child: const Text('Restablecer'),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: audioController,
        builder: (context, _) {
          final enabled = audioController.eqEnabled;
          final activePreset = audioController.eqPreset;
          final bands = audioController.eqBands;
          final minDb = audioController.eqMinDb;
          final maxDb = audioController.eqMaxDb;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Interruptor principal ON/OFF
              Container(
                decoration: BoxDecoration(
                  color: tokens.surfaceCard,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SwitchListTile(
                  value: enabled,
                  onChanged: audioController.setEqualizerEnabled,
                  title: const Text('Ecualizador activo'),
                  subtitle: Text(
                    audioController.eqHardwareReady
                        ? '${bands.length} bandas nativas Android (${minDb.round()} a +${maxDb.round()} dB)'
                        : 'Ajuste nativo listo · se aplicará automáticamente al reproducir',
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Selector de presets
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text(
                  'PRESETS',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    letterSpacing: 0.9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.surfaceCard,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: EqualizerPreset.values.map((preset) {
                    final selected = activePreset == preset;
                    return ChoiceChip(
                      label: Text(preset.label),
                      selected: selected,
                      selectedColor: theme.colorScheme.primary,
                      labelStyle: TextStyle(
                        color: selected ? theme.colorScheme.onPrimary : null,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: enabled
                          ? (_) => audioController.applyEqualizerPreset(preset)
                          : null,
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 18),

              // Bandas verticales
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Row(
                  children: [
                    Text(
                      'BANDAS DE FRECUENCIA',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        letterSpacing: 0.9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '+${maxDb.round()} / ${minDb.round()} dB',
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: enabled ? 1.0 : 0.45,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 18, 10, 16),
                  decoration: BoxDecoration(
                    color: tokens.surfaceCard,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: bands.map((band) {
                      final rounded = band.gainDb.round();
                      final sign = rounded > 0 ? '+' : '';
                      return Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$sign$rounded dB',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11.5,
                                color: enabled && rounded != 0
                                    ? theme.colorScheme.primary
                                    : tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              height: 200,
                              child: RotatedBox(
                                quarterTurns: 3,
                                child: Slider(
                                  value: band.gainDb.clamp(minDb, maxDb),
                                  min: minDb,
                                  max: maxDb,
                                  onChanged: enabled
                                      ? (val) => audioController
                                          .setEqualizerBandGain(band.index, val)
                                      : null,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              band.formattedFrequency,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11.5,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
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
