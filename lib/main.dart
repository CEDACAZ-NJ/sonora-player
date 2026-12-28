import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'services/artwork_cache_service.dart';
import 'services/settings_service.dart';
import 'services/sonora_audio_handler.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settingsService = SettingsService();
  await settingsService.init();

  final artworkCacheService = ArtworkCacheService();

  final audioHandler = await AudioService.init<SonoraAudioHandler>(
    builder: () => SonoraAudioHandler(
      settingsService: settingsService,
      artworkCacheService: artworkCacheService,
    ),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.sonora.sonora_player.channel.audio',
      androidNotificationChannelName: 'Reproducción de Sonora',
      androidNotificationChannelDescription:
          'Controles de reproducción en segundo plano y pantalla de bloqueo',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      notificationColor: SonoraBaseTokens.cobre,
      artDownscaleWidth: 300,
      artDownscaleHeight: 300,
    ),
  );

  await audioHandler.initEngine();

  runApp(
    SonoraApp(
      settingsService: settingsService,
      artworkCacheService: artworkCacheService,
      audioHandler: audioHandler,
    ),
  );
}
