/// Presets de ecualización de 5 bandas expresados como valores normalizados
/// de -1.0 a +1.0 (que luego se escalan al rango real min/max dB del dispositivo).
enum EqualizerPreset {
  flat('flat', 'Plana / Normal', [0.0, 0.0, 0.0, 0.0, 0.0]),
  bassBoost('bass_boost', 'Graves potentes', [0.60, 0.35, 0.0, 0.05, 0.15]),
  vocal('vocal', 'Vocal', [-0.20, 0.05, 0.45, 0.35, -0.10]),
  rock('rock', 'Rock', [0.40, 0.15, -0.15, 0.25, 0.45]),
  pop('pop', 'Pop', [-0.10, 0.25, 0.40, 0.20, -0.10]),
  jazz('jazz', 'Jazz', [0.30, 0.10, -0.10, 0.20, 0.35]),
  acoustic('acoustic', 'Acústica', [0.25, 0.15, 0.10, 0.30, 0.20]),
  electronic('electronic', 'Electrónica', [0.55, 0.25, -0.10, 0.20, 0.50]),
  custom('custom', 'Personalizado', [0.0, 0.0, 0.0, 0.0, 0.0]);

  const EqualizerPreset(this.storageKey, this.label, this.normalizedGains);

  final String storageKey;
  final String label;
  final List<double> normalizedGains;

  static EqualizerPreset fromKey(String? key) {
    return EqualizerPreset.values.firstWhere(
      (p) => p.storageKey == key,
      orElse: () => EqualizerPreset.flat,
    );
  }

  /// Convierte los pesos del preset a decibelios respetando los límites del equipo.
  List<double> gainsInDecibels({
    required int bandCount,
    required double minDb,
    required double maxDb,
  }) {
    final safeHalfRange =
        ((maxDb - minDb) / 2.0).clamp(6.0, 15.0) * 0.65; // Curva musical sin saturar
    return List<double>.generate(bandCount, (i) {
      final srcIdx = bandCount <= 1
          ? 0
          : ((i * (normalizedGains.length - 1)) / (bandCount - 1)).round();
      final norm = normalizedGains[srcIdx.clamp(0, normalizedGains.length - 1)];
      return (norm * safeHalfRange).clamp(minDb, maxDb);
    });
  }
}

class EqualizerBandData {
  const EqualizerBandData({
    required this.index,
    required this.centerFrequencyHz,
    required this.gainDb,
  });

  final int index;
  final double centerFrequencyHz;
  final double gainDb;

  String get formattedFrequency {
    if (centerFrequencyHz >= 1000) {
      final khz = centerFrequencyHz / 1000.0;
      return khz == khz.truncateToDouble()
          ? '${khz.toInt()} kHz'
          : '${khz.toStringAsFixed(1)} kHz';
    }
    return '${centerFrequencyHz.round()} Hz';
  }

  EqualizerBandData copyWith({double? gainDb}) {
    return EqualizerBandData(
      index: index,
      centerFrequencyHz: centerFrequencyHz,
      gainDb: gainDb ?? this.gainDb,
    );
  }
}
