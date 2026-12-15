package com.ruangrencana.ruangrencana

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val DYNAMIC_COLOR_CHANNEL =
            "com.ruangrencana.ruangrencana/dynamic_color"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DYNAMIC_COLOR_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDynamicSeedColors" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        try {
                            val primary = getColor(android.R.color.system_accent1_500)
                            val secondary = getColor(android.R.color.system_accent2_500)
                            val tertiary = getColor(android.R.color.system_accent3_500)
                            result.success(
                                mapOf(
                                    "supported" to true,
                                    "primary" to primary,
                                    "secondary" to secondary,
                                    "tertiary" to tertiary,
                                ),
                            )
                        } catch (_: Exception) {
                            result.success(mapOf("supported" to false))
                        }
                    } else {
                        result.success(mapOf("supported" to false))
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
