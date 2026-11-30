package com.example.soundify

import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : AudioServiceFragmentActivity() {
    private var deviceSecurityChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        deviceSecurityChannel = MethodChannel(
            messenger,
            "soundify/device_security",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkStatus" -> result.success(
                        AndroidDeviceSecurityChecker.checkStatus(applicationContext),
                    )
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        deviceSecurityChannel?.setMethodCallHandler(null)
        deviceSecurityChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
