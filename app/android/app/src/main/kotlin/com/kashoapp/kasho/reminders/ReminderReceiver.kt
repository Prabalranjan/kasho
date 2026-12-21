package com.kashoapp.kasho.reminders

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import com.kashoapp.kasho.capture.HeadlessGate
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor

/**
 * Daily reminders (WP 1e-03). A fired alarm re-arms itself for tomorrow,
 * then runs the Dart entry point `reminderInBackground` (main.dart) once on
 * a headless engine, taking turns with background capture (HeadlessGate).
 * After a reboot or an app update the alarms are armed again.
 */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> ReminderScheduler.arm(context)
            ReminderScheduler.ACTION_FIRE -> {
                val kind = intent.getStringExtra(ReminderScheduler.EXTRA_KIND) ?: return
                ReminderScheduler.armOne(context, kind)
                val pending = goAsync()
                ReminderRun(context.applicationContext, kind) { pending.finish() }.start()
            }
        }
    }
}

/** One headless reminder run; [onEnd] is called once, whatever happens. */
private class ReminderRun(
    private val context: Context,
    private val kind: String,
    private val onEnd: () -> Unit,
) {
    private val main = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private var entered = false
    private var ended = false
    private val giveUp = Runnable { end() }

    fun start() {
        // Within the broadcast's time, even when a capture run goes first.
        main.postDelayed(giveUp, TIMEOUT_MS)
        HeadlessGate.enter {
            if (ended) {
                HeadlessGate.leave()
            } else {
                entered = true
                launch()
            }
        }
    }

    private fun launch() {
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(context)
            loader.ensureInitializationComplete(context, null)
            val e = FlutterEngine(context)
            engine = e
            ReminderChannel(context, onDone = { main.post { end() } })
                .register(e.dartExecutor.binaryMessenger)
            com.kashoapp.kasho.widgets.WidgetChannel(context).register(e.dartExecutor.binaryMessenger)
            e.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(loader.findAppBundlePath(), ENTRY),
                listOf(kind),
            )
        } catch (e: Exception) {
            end()
        }
    }

    private fun end() {
        if (ended) return
        ended = true
        main.removeCallbacks(giveUp)
        try {
            engine?.destroy()
        } catch (e: Exception) {
            // Already gone.
        }
        engine = null
        if (entered) HeadlessGate.leave()
        onEnd()
    }

    private companion object {
        const val ENTRY = "reminderInBackground"
        const val TIMEOUT_MS = 40_000L
    }
}
