import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'services/audio_controller.dart';
import 'services/library_service.dart';
import 'services/permission_service.dart';
import 'services/settings_service.dart';

class SonoraApp extends StatefulWidget {
  const SonoraApp({
    super.key,
    required this.settingsService,
  });

  final SettingsService settingsService;

  @override
  State<SonoraApp> createState() => _SonoraAppState();
}

class _SonoraAppState extends State<SonoraApp> {
  late final PermissionService _permissionService;
  late final LibraryService _libraryService;
  late final AudioController _audioController;

  @override
  void initState() {
    super.initState();
    _permissionService = PermissionService();
    _libraryService = LibraryService(widget.settingsService);
    _audioController = AudioController(widget.settingsService);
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
        return MaterialApp(
          title: 'Sonora',
          debugShowCheckedModeBanner: false,
          themeMode: widget.settingsService.settings.themeMode,
          theme: SonoraTheme.light(),
          darkTheme: SonoraTheme.dark(),
          home: HomeScreen(
            permissionService: _permissionService,
            settingsService: widget.settingsService,
            libraryService: _libraryService,
            audioController: _audioController,
          ),
        );
      },
    );
  }
}
