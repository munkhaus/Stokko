package com.munkhaus.stokko

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.munkhaus.stokko/widget"
        ).setMethodCallHandler { call, result ->
            if (call.method == "syncWidgetSnapshot") {
                val prefs = getSharedPreferences(
                    StokkoWidgetProvider.PREFS_NAME,
                    Context.MODE_PRIVATE
                )
                val editor = prefs.edit()
                call.argument<String>("totalWealthFormatted")
                    ?.let { editor.putString("totalWealthFormatted", it) }
                call.argument<String>("returnLine")
                    ?.let { editor.putString("returnLine", it) }
                call.argument<String>("direction")
                    ?.let { editor.putString("direction", it) }
                call.argument<String>("directionLabel")
                    ?.let { editor.putString("directionLabel", it) }
                call.argument<String>("topAdvice")
                    ?.let { editor.putString("topAdvice", it) }
                call.argument<String>("updatedAt")
                    ?.let { editor.putString("updatedAt", it) }
                call.argument<String>("baseCurrency")
                    ?.let { editor.putString("baseCurrency", it) }
                call.argument<Number>("startingCapitalMinor")
                    ?.let { editor.putLong("startingCapitalMinor", it.toLong()) }
                call.argument<Number>("cashMinor")
                    ?.let { editor.putLong("cashMinor", it.toLong()) }
                call.argument<String>("holdingsJson")
                    ?.let { editor.putString("holdingsJson", it) }
                editor.apply()

                StokkoWidgetProvider.renderAllWidgets(applicationContext)
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }
}
