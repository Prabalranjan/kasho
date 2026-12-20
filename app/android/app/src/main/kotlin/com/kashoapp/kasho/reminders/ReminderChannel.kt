package com.kashoapp.kasho.reminders

import android.content.Context
import com.kashoapp.kasho.capture.SpendNotifier
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The method channel behind lib/platform/reminder_bridge.dart (WP 1e-03).
 * [onDone] is set on a headless reminder engine: Dart says it is done.
 */
class ReminderChannel(
    private val context: Context,
    private val onDone: (() -> Unit)? = null,
) : MethodChannel.MethodCallHandler {

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, NAME).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "schedule" -> {
                    ReminderScheduler.configure(
                        context,
                        call.argument<Boolean>("enabled") == true,
                        call.argument<Int>("morning") ?: DEFAULT_MORNING,
                        call.argument<Int>("night") ?: DEFAULT_NIGHT,
                    )
                    result.success(null)
                }
                "post" -> result.success(
                    SpendNotifier.post(
                        context,
                        call.argument<String>("title") ?: "Kasho",
                        call.argument<String>("text") ?: "",
                        call.argument<String>("publicText") ?: "Kasho",
                        SpendNotifier.REMINDERS,
                    ),
                )
                "done" -> {
                    result.success(null)
                    onDone?.invoke()
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            // Generic on purpose: no notification text.
            result.error("reminders", "Reminder error", null)
        }
    }

    companion object {
        const val NAME = "com.kashoapp.kasho/reminders"
        private const val DEFAULT_MORNING = 8 * 60 + 30
        private const val DEFAULT_NIGHT = 21 * 60 + 30
    }
}
