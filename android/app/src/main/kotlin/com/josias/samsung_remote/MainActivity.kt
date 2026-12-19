package com.josias.samsung_remote

import android.content.Context
import android.hardware.ConsumerIrManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Emissor infravermelho do celular (ConsumerIrManager), usado como controle sem Wi-Fi. */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ir = getSystemService(Context.CONSUMER_IR_SERVICE) as? ConsumerIrManager
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_tv_remote/ir")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasEmitter" -> result.success(ir?.hasIrEmitter() == true)
                    "transmit" -> {
                        val freq = call.argument<Int>("frequency")
                        val pattern = call.argument<List<Int>>("pattern")
                        if (ir == null || !ir.hasIrEmitter() || freq == null || pattern == null) {
                            result.error("NO_IR", "Este celular não tem emissor infravermelho.", null)
                        } else {
                            ir.transmit(freq, pattern.toIntArray())
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}