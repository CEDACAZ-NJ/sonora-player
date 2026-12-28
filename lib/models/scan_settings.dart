import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'now_playing_style.dart';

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
    required this.palette,
    required this.useDynamicSystemColor,
    required this.artworkDynamicColorsEnabled,
    required this.nowPlayingStyle,
    required this.crossfadeSeconds,
  });

  static const List<String> supportedFormats = [
    'mp3',
    'm4a',
    'wav',
    'flac',
    'ogg',
    'aac',
  ];

  static const int maxCrossfadeSeconds = 14;

  final Set<String> allowedFormats;
  final FolderFilterMode folderFilterMode;
  final Set<String> selectedFolders;
  final bool antiWhatsAppEnabled;
  final bool hideShortAudios;
  final int minDurationSeconds;
  final ThemeMode themeMode;
  final SonoraPalette palette;
  final bool useDynamicSystemColor;
  final bool artworkDynamicColorsEnabled;
  final NowPlayingStyle nowPlayingStyle;
  final int crossfadeSeconds;

  factory ScanSettings.defaults() {
    return ScanSettings(
      allowedFormats: Set<String>.from(supportedFormats),
      folderFilterMode: FolderFilterMode.exclude,
      selectedFolders: const <String>{},
      antiWhatsAppEnabled: true,
      hideShortAudios: true,
      minDurationSeconds: 30,
      themeMode: ThemeMode.system,
      palette: SonoraPalette.sonoraBase,
      useDynamicSystemColor: false,
      artworkDynamicColorsEnabled: true,
      nowPlayingStyle: NowPlayingStyle.classic,
      crossfadeSeconds: 0,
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
    SonoraPalette? palette,
    bool? useDynamicSystemColor,
    bool? artworkDynamicColorsEnabled,
    NowPlayingStyle? nowPlayingStyle,
    int? crossfadeSeconds,
  }) {
    return ScanSettings(
      allowedFormats: allowedFormats ?? this.allowedFormats,
      folderFilterMode: folderFilterMode ?? this.folderFilterMode,
      selectedFolders: selectedFolders ?? this.selectedFolders,
      antiWhatsAppEnabled: antiWhatsAppEnabled ?? this.antiWhatsAppEnabled,
      hideShortAudios: hideShortAudios ?? this.hideShortAudios,
      minDurationSeconds: minDurationSeconds ?? this.minDurationSeconds,
      themeMode: themeMode ?? this.themeMode,
      palette: palette ?? this.palette,
      useDynamicSystemColor:
          useDynamicSystemColor ?? this.useDynamicSystemColor,
      artworkDynamicColorsEnabled:
          artworkDynamicColorsEnabled ?? this.artworkDynamicColorsEnabled,
      nowPlayingStyle: nowPlayingStyle ?? this.nowPlayingStyle,
      crossfadeSeconds: crossfadeSeconds ?? this.crossfadeSeconds,
    );
  }
}
