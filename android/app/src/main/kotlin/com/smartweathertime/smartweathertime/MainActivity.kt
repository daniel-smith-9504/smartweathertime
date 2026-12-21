package com.smartweathertime.smartweathertime

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        WeatherUi.ensureChannels(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NativeBridge.CHANNEL).setMethodCallHandler { call, result ->
            try {
                NativeBridge.handle(this, call, result)
            } catch (e: Exception) {
                result.error("native_error", e.message, null)
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        NativeBridge.onPermissionResult(requestCode, grantResults)
    }
}