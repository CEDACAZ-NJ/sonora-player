class LyricLine {
  const LyricLine({
    required this.text,
    this.timestamp,
  });

  final String text;
  final Duration? timestamp;
}

class LyricsData {
  const LyricsData({
    required this.lines,
    required this.isSynced,
    required this.sourceLabel,
  });

  final List<LyricLine> lines;
  final bool isSynced;
  final String sourceLabel;

  bool get isEmpty => lines.isEmpty;

  /// Devuelve el índice de la línea activa para [position] si la letra está sincronizada.
  int activeLineIndex(Duration position) {
    if (!isSynced || lines.isEmpty) return -1;
    int active = -1;
    for (int i = 0; i < lines.length; i++) {
      final ts = lines[i].timestamp;
      if (ts != null && position >= ts) {
        active = i;
      } else if (ts != null && position < ts) {
        break;
      }
    }
    return active;
  }
}
