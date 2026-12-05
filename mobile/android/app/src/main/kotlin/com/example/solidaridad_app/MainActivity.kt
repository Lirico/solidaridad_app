package com.example.solidaridad_app

import com.solidaridad.poc_verifone.PsdkBridge
import com.verifone.vhq.api.preferences.createNew
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
    companion object {
        private var sharedBridge: PsdkBridge? = null
    }
    private var psdkBridge: PsdkBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val bridge = sharedBridge ?: PsdkBridge(applicationContext).also { sharedBridge = it }
        psdkBridge = bridge

        MethodChannel(
            messenger,
            PsdkBridge.METHOD_CHANNEL,
        ).setMethodCallHandler(bridge)

        EventChannel(
            messenger,
            PsdkBridge.EVENT_CHANNEL,
        ).setStreamHandler(bridge)

        MethodChannel(
            messenger,
            "com.example.solidaridad_app/vhq",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).setMethodCallHandler { call, result ->
            if (call.method == "getTerminalId") {
                val context = applicationContext
                val config = createNew(context.contentResolver, context.packageName)
                result.success(
                    config.inSingleInstanceContainer("terminal_settings").getString("terminal_id", ""),
                )
            } else {
                result.notImplemented()
            }
        }
    }
}
