import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/artwork_cache_service.dart';
import 'services/audio_controller.dart';
import 'services/library_service.dart';
import 'services/lyrics_service.dart';
import 'services/permission_service.dart';
import 'services/settings_service.dart';
import 'services/sonora_audio_handler.dart';
import 'theme/app_theme.dart';

class SonoraApp extends StatefulWidget {
  const SonoraApp({
    super.key,
    required this.settingsService,
    required this.artworkCacheService,
    required this.audioHandler,
  });

  final SettingsService settingsService;
  final ArtworkCacheService artworkCacheService;
  final SonoraAudioHandler audioHandler;

  @override
  State<SonoraApp> createState() => _SonoraAppState();
}

class _SonoraAppState extends State<SonoraApp> {
  late final PermissionService _permissionService;
  late final LibraryService _libraryService;
  late final AudioController _audioController;
  late final LyricsService _lyricsService;

  Color? _systemAccentColor;

  @override
  void initState() {
    super.initState();
    _permissionService = PermissionService();
    _libraryService = LibraryService(widget.settingsService);
    _audioController = AudioController(widget.audioHandler);
    _lyricsService = LyricsService();
    _loadSystemAccentColor();
  }

  Future<void> _loadSystemAccentColor() async {
    final accent = await _permissionService.getSystemAccentColor();
    if (!mounted) return;
    if (accent != _systemAccentColor) {
      setState(() => _systemAccentColor = accent);
    }
  }

  @override
  void dispose() {
    _audioController.dispose();
    _libraryService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settingsService,
      builder: (context, _) {
        final settings = widget.settingsService.settings;
        return MaterialApp(
          title: 'Sonora',
          debugShowCheckedModeBanner: false,
          themeMode: settings.themeMode,
          theme: SonoraTheme.build(
            brightness: Brightness.light,
            palette: settings.palette,
            systemAccentColor: _systemAccentColor,
            useDynamicSystemColor: settings.useDynamicSystemColor,
          ),
          darkTheme: SonoraTheme.build(
            brightness: Brightness.dark,
            palette: settings.palette,
            systemAccentColor: _systemAccentColor,
            useDynamicSystemColor: settings.useDynamicSystemColor,
          ),
          home: HomeScreen(
            permissionService: _permissionService,
            settingsService: widget.settingsService,
            libraryService: _libraryService,
            audioController: _audioController,
            artworkCacheService: widget.artworkCacheService,
            lyricsService: _lyricsService,
            supportsDynamicSystemColor: _systemAccentColor != null,
          ),
        );
      },
    );
  }
}
