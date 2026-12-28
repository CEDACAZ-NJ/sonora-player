enum NowPlayingStyle {
  classic('classic', 'Clásico', 'Carátula cuadrada con bordes suaves'),
  vinyl('vinyl', 'Vinilo / Disco', 'Carátula circular giratoria'),
  immersive('immersive', 'Tarjeta inmersiva', 'Carátula ampliada con controles flotantes');

  const NowPlayingStyle(this.storageKey, this.label, this.description);

  final String storageKey;
  final String label;
  final String description;

  static NowPlayingStyle fromKey(String? key) {
    return NowPlayingStyle.values.firstWhere(
      (s) => s.storageKey == key,
      orElse: () => NowPlayingStyle.classic,
    );
  }

  NowPlayingStyle get next {
    final idx = (index + 1) % NowPlayingStyle.values.length;
    return NowPlayingStyle.values[idx];
  }
}
