package com.zg0ul.suuuperXO.suuuperxo

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val icons = LauncherIcons(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "suuuperxo/app_icon")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "current" -> result.success(icons.current())
                    "change" -> {
                        val icon = call.arguments as? String
                        if (icon != null && icon in LauncherIcons.aliases) {
                            result.success(null)
                            startActivity(IconChangeActivity.intent(this, icon))
                            finishAndRemoveTask()
                        } else {
                            result.error("unknown_icon", icon, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
