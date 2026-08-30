package com.example.pristupny_simulator_zobrazeni_multimetru

import android.content.Context
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channels = listOf(
        "com.example.mluvici_kalkulacka/accessibility",
        "com.example.pristupny_simulator_zobrazeni_multimetru/accessibility"
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val am = getSystemService(Context.ACCESSIBILITY_SERVICE) as AccessibilityManager
        for (name in channels) {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, name).setMethodCallHandler { call, result ->
                if (call.method == "isTalkBackEnabled") {
                    val enabled = am.isEnabled && am.isTouchExplorationEnabled
                    result.success(enabled)
                } else {
                    result.notImplemented()
                }
            }
        }
    }
}
