class Formatters {
  Formatters._();

  static String duration(Duration d) {
    if (d.isNegative) return '0:00';
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
    }
    return '$minutes:$seconds';
  }

  static String extractFolderPath(String filePath) {
    final normalized = filePath.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    if (idx <= 0) return '/';
    return normalized.substring(0, idx);
  }

  static String extractFolderName(String folderPath) {
    final normalized = folderPath.replaceAll('\\', '/');
    final trimmed = normalized.endsWith('/') && normalized.length > 1
        ? normalized.substring(0, normalized.length - 1)
        : normalized;
    final idx = trimmed.lastIndexOf('/');
    if (idx < 0 || idx == trimmed.length - 1) return trimmed;
    return trimmed.substring(idx + 1);
  }

  static String extractFileName(String filePath) {
    final normalized = filePath.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    if (idx < 0 || idx == normalized.length - 1) return normalized;
    return normalized.substring(idx + 1);
  }

  static String extractExtension(String filePath) {
    final fileName = extractFileName(filePath);
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return '';
    return fileName.substring(dot + 1).toLowerCase();
  }

  static String shortenStoragePath(String folderPath) {
    const primary = '/storage/emulated/0';
    if (folderPath == primary) return 'Almacenamiento interno';
    if (folderPath.startsWith('$primary/')) {
      return folderPath.substring(primary.length + 1);
    }
    return folderPath;
  }

  static String pluralize(int count, String singular, String plural) {
    return '$count ${count == 1 ? singular : plural}';
  }
}
