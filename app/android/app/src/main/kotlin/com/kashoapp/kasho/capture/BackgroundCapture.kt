package com.kashoapp.kasho.capture

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * Capture while the app is closed (ADR-0013 section 5). When the listener
 * queues an alert and no Kasho screen is listening, a headless Flutter engine
 * runs the Dart entry point `captureInBackground` (main.dart) once, after a
 * short delay that gathers a burst of alerts. One run at a time; an alert
 * that arrives during a run starts one more after it. While a run is going
 * the app's own screen gets an empty queue, so the two never take the same
 * items, and it is told to drain when the run ends.
 */
object BackgroundCapture {
    private const val ENTRY = "captureInBackground"
    private const val CHANNEL = "com.kashoapp.kasho/background"
    private const val DELAY_MS = 2500L
    private const val TIMEOUT_MS = 60_000L

    private val main = Handler(Looper.getMainLooper())

    @Volatile
    var running = false
        private set

    private var again = false
    private var engine: FlutterEngine? = null
    private val start = Runnable { startNow() }
    private val giveUp = Runnable { finish() }

    /** An alert was queued: run soon unless an app screen will drain it. */
    fun schedule(context: Context) {
        val app = context.applicationContext
        main.post {
            if (CaptureEvents.sink != null) return@post
            if (running) {
                again = true
                return@post
            }
            appContext = app
            main.removeCallbacks(start)
            main.postDelayed(start, DELAY_MS)
        }
    }

    private var appContext: Context? = null

    /** This run holds HeadlessGate (one headless engine at a time). */
    private var holding = false

    private fun startNow() {
        val context = appContext ?: return
        if (running || CaptureEvents.sink != null) return
        running = true
        again = false
        // Takes turns with a reminder run (WP 1e-03).
        HeadlessGate.enter {
            holding = true
            launch(context)
        }
    }

    private fun launch(context: Context) {
        // An app screen opened while waiting: it drains the queue itself.
        if (CaptureEvents.sink != null) {
            finish()
            return
        }
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(context)
            loader.ensureInitializationComplete(context, null)
            val e = FlutterEngine(context)
            engine = e
            CaptureChannel(context, background = true).register(e.dartExecutor.binaryMessenger)
            com.kashoapp.kasho.widgets.WidgetChannel(context).register(e.dartExecutor.binaryMessenger)
            MethodChannel(e.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
                result.success(null)
                if (call.method == "done") main.post { finish() }
            }
            e.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(loader.findAppBundlePath(), ENTRY),
            )
            main.postDelayed(giveUp, TIMEOUT_MS)
        } catch (e: Exception) {
            finish()
        }
    }

    private fun finish() {
        main.removeCallbacks(giveUp)
        try {
            engine?.destroy()
        } catch (e: Exception) {
            // Already gone.
        }
        engine = null
        running = false
        if (holding) {
            holding = false
            HeadlessGate.leave()
        }
        // An app screen that opened meanwhile drains what is left.
        CaptureEvents.notifyNew()
        if (again) {
            again = false
            appContext?.let { schedule(it) }
        }
    }
}
