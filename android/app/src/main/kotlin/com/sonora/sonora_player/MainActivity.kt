package com.sonora.sonora_player

import android.os.Build
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Extiende [AudioServiceActivity] para compartir el motor Flutter con el servicio
 * en segundo plano de `just_audio_background`, evitando cierres al apagar pantalla
 * o cambiar de aplicación.
 */
class MainActivity : AudioServiceActivity() {
    companion object {
        private const val DEVICE_CHANNEL = "com.sonora.sonora_player/device"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSdkInt" -> result.success(Build.VERSION.SDK_INT)
                    else -> result.notImplemented()
                }
            }
    }
}
