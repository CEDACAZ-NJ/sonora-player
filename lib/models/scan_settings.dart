import 'package:flutter/material.dart';

enum FolderFilterMode {
  exclude,
  include,
}

class ScanSettings {
  const ScanSettings({
    required this.allowedFormats,
    required this.folderFilterMode,
    required this.selectedFolders,
    required this.antiWhatsAppEnabled,
    required this.hideShortAudios,
    required this.minDurationSeconds,
    required this.themeMode,
  });

  static const List<String> supportedFormats = [
    'mp3',
    'm4a',
    'wav',
    'flac',
    'ogg',
    'aac',
  ];

  final Set<String> allowedFormats;
  final FolderFilterMode folderFilterMode;
  final Set<String> selectedFolders;
  final bool antiWhatsAppEnabled;
  final bool hideShortAudios;
  final int minDurationSeconds;
  final ThemeMode themeMode;

  factory ScanSettings.defaults() {
    return ScanSettings(
      allowedFormats: Set<String>.from(supportedFormats),
      folderFilterMode: FolderFilterMode.exclude,
      selectedFolders: const <String>{},
      antiWhatsAppEnabled: true,
      hideShortAudios: true,
      minDurationSeconds: 30,
      themeMode: ThemeMode.system,
    );
  }

  ScanSettings copyWith({
    Set<String>? allowedFormats,
    FolderFilterMode? folderFilterMode,
    Set<String>? selectedFolders,
    bool? antiWhatsAppEnabled,
    bool? hideShortAudios,
    int? minDurationSeconds,
    ThemeMode? themeMode,
  }) {
    return ScanSettings(
      allowedFormats: allowedFormats ?? this.allowedFormats,
      folderFilterMode: folderFilterMode ?? this.folderFilterMode,
      selectedFolders: selectedFolders ?? this.selectedFolders,
      antiWhatsAppEnabled: antiWhatsAppEnabled ?? this.antiWhatsAppEnabled,
      hideShortAudios: hideShortAudios ?? this.hideShortAudios,
      minDurationSeconds: minDurationSeconds ?? this.minDurationSeconds,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}
