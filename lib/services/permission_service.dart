import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

enum AudioPermissionResult {
  granted,
  denied,
  permanentlyDenied,
}

class PermissionService {
  static const MethodChannel _deviceChannel =
      MethodChannel('com.sonora.sonora_player/device');

  int? _cachedSdkInt;

  Future<int> getAndroidSdkInt() async {
    if (!Platform.isAndroid) return 0;
    if (_cachedSdkInt != null) return _cachedSdkInt!;
    try {
      final sdk = await _deviceChannel.invokeMethod<int>('getSdkInt');
      _cachedSdkInt = sdk ?? 33;
    } catch (_) {
      _cachedSdkInt = 33;
    }
    return _cachedSdkInt!;
  }

  Future<Permission> _audioPermissionForDevice() async {
    final sdk = await getAndroidSdkInt();
    // Android 13 (API 33) y superior usa READ_MEDIA_AUDIO;
    // Android 12 (API 32) y anteriores usa READ_EXTERNAL_STORAGE.
    return sdk >= 33 ? Permission.audio : Permission.storage;
  }

  Future<bool> hasAudioPermission() async {
    if (!Platform.isAndroid) return true;
    final permission = await _audioPermissionForDevice();
    final status = await permission.status;
    return status.isGranted || status.isLimited;
  }

  Future<AudioPermissionResult> requestAudioPermission() async {
    if (!Platform.isAndroid) return AudioPermissionResult.granted;

    final sdk = await getAndroidSdkInt();
    final audioPermission = await _audioPermissionForDevice();
    final audioStatus = await audioPermission.request();

    if (audioStatus.isGranted || audioStatus.isLimited) {
      // En Android 13+ solicitamos también permiso de notificaciones para los
      // controles de pantalla de bloqueo / barra de notificaciones sin bloquear
      // el acceso a la biblioteca si el usuario decide rechazarlo.
      if (sdk >= 33) {
        final notifStatus = await Permission.notification.status;
        if (notifStatus.isDenied) {
          await Permission.notification.request();
        }
      }
      return AudioPermissionResult.granted;
    }

    if (audioStatus.isPermanentlyDenied) {
      return AudioPermissionResult.permanentlyDenied;
    }
    return AudioPermissionResult.denied;
  }

  Future<bool> openSettings() => openAppSettings();
}
