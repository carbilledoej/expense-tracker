package com.example.expense_tracker

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Connects the app with the home screen widget. See lib/home_widget.dart. */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    // Kept until the app asks, because Flutter may still be starting.
    private var addRequested = false

    override fun onCreate(savedInstanceState: Bundle?) {
        // Android repeats the old intent when it brings the app back.
        if (savedInstanceState == null) checkAdd(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (checkAdd(intent)) channel?.invokeMethod("add", null)
    }

    private fun checkAdd(intent: Intent?): Boolean {
        val fromRecents =
            (intent?.flags ?: 0) and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        val add = intent?.action == ExpenseWidget.ACTION_ADD && !fromRecents
        if (add) addRequested = true
        return add
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "alkansaya/widget",
        ).also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "refresh" -> {
                        ExpenseWidget.refresh(applicationContext)
                        result.success(null)
                    }
                    "takeAdd" -> {
                        result.success(addRequested)
                        addRequested = false
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }
}
