package com.example.soundify

import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : AudioServiceFragmentActivity() {
    private val equalizer = PlaybackEqualizer()
    private var equalizerChannel: MethodChannel? = null
    private var deviceSecurityChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        equalizerChannel = MethodChannel(messenger, "soundify/equalizer").also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "apply" -> result.success(equalizer.apply(
                        call.argument<Int>("sessionId") ?: 0,
                        call.argument<String>("preset") ?: "normal",
                        call.argument<List<Number>>("frequencies") ?: emptyList(),
                        call.argument<List<Number>>("gains") ?: emptyList(),
                    ))
                    "release" -> {
                        equalizer.release()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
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
        equalizerChannel?.setMethodCallHandler(null)
        equalizerChannel = null
        equalizer.release()
        deviceSecurityChannel?.setMethodCallHandler(null)
        deviceSecurityChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
