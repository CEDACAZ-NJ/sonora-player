package com.sonora.sonora_player

import android.os.Build
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Extiende [AudioServiceActivity] para compartir el motor Flutter con el servicio
 * en primer plano de `audio_service`, evitando cierres al apagar pantalla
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
                    "getSystemAccentColor" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            try {
                                val accent = applicationContext.getColor(
                                    android.R.color.system_accent1_500
                                )
                                result.success(accent)
                            } catch (_: Exception) {
                                result.success(null)
                            }
                        } else {
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
