import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'app.dart';
import 'core/theme/app_theme.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.sonora.sonora_player.channel.audio',
    androidNotificationChannelName: 'Reproducción de Sonora',
    androidNotificationChannelDescription:
        'Controles de reproducción en segundo plano y pantalla de bloqueo',
    androidNotificationOngoing: true,
    androidStopForegroundOnPause: true,
    notificationColor: SonoraColors.accent,
    artDownscaleWidth: 256,
    artDownscaleHeight: 256,
  );

  final settingsService = SettingsService();
  await settingsService.init();

  runApp(SonoraApp(settingsService: settingsService));
}
