package com.kashoapp.kasho.widgets

import android.content.Context
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The home-screen widgets' channel (CEO 2026-12-21). Dart sends the
 * widgets' display text (amounts already masked when the user hides them);
 * nothing here does money arithmetic or sees an entry.
 */
class WidgetChannel(private val context: Context) : MethodChannel.MethodCallHandler {

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, NAME).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "update" -> {
                val json = call.arguments as? String
                result.success(null)
                // Drawing the tank and bars takes the main thread long
                // enough to stutter an animation: do it on a worker.
                if (json != null) {
                    KashoWidgets.worker.execute {
                        try {
                            KashoWidgets.save(context, json)
                            KashoWidgets.refreshAll(context)
                        } catch (e: Exception) {
                            // A widget that can't draw never breaks the app.
                        }
                    }
                }
            }
            "takeLaunchAction" -> {
                val action = pendingAction
                pendingAction = null
                result.success(action)
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        const val NAME = "kasho/widgets"

        /** The intent action of a widget's "+ Add spend". */
        const val ACTION_ADD_SPEND = "com.kashoapp.kasho.ADD_SPEND"

        /** What a widget tap asked for, until Dart takes it. */
        @Volatile
        var pendingAction: String? = null

        /** Remembers what [intent] (the activity's launch) asked for. */
        fun noteLaunch(intent: Intent?) {
            if (intent?.action == ACTION_ADD_SPEND) pendingAction = "add_spend"
        }
    }
}
