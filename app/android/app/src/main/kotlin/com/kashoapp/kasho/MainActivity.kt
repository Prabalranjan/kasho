package com.kashoapp.kasho

import android.content.ComponentName
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.view.Display
import com.kashoapp.kasho.capture.CaptureChannel
import com.kashoapp.kasho.capture.CaptureEvents
import com.kashoapp.kasho.capture.NotifyPermission
import com.kashoapp.kasho.capture.KashoNotificationListener
import com.kashoapp.kasho.security.BackupKeyChannel
import io.flutter.embedding.android.FlutterFragmentActivity
import com.kashoapp.kasho.reminders.ReminderChannel
import com.kashoapp.kasho.widgets.WidgetChannel
import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine

/**
 * The one screen. A [FlutterFragmentActivity] because the app lock's
 * fingerprint/PIN prompt (local_auth, WP 1e-02) needs a FragmentActivity.
 */
class MainActivity : FlutterFragmentActivity() {
    /** Backup files and FLAG_SECURE (WP 1e-02); registered at construction. */
    private val documents = DocumentChannel(this)

    override fun onCreate(savedInstanceState: Bundle?) {
        // A widget's "+ Add spend" (CEO 2026-12-21); Dart takes it on open.
        WidgetChannel.noteLaunch(intent)
        super.onCreate(savedInstanceState)
        // App lock on: hidden from recents before the first frame.
        DocumentChannel.restoreSecure(this)
        preferHighestRefreshRate()
    }

    override fun onDestroy() {
        documents.onDestroy()
        super.onDestroy()
    }

    override fun onResume() {
        super.onResume()
        rebindListener()
    }

    /**
     * Android unbinds the notification listener after an app update and under
     * Samsung battery limits, so payments stop being captured although access
     * is still on (ADR-0012). Ask for a rebind each time the app comes to front.
     */
    private fun rebindListener() {
        val component = ComponentName(this, KashoNotificationListener::class.java)
        val enabled = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners",
        ) ?: return
        if (enabled.split(':').none { ComponentName.unflattenFromString(it) == component }) return
        try {
            NotificationListenerService.requestRebind(component)
        } catch (e: Exception) {
            // Already bound, or refused: nothing to do.
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Automatic tracking (ADR-0012): drain the encrypted queue, settings.
        CaptureChannel(applicationContext, activity = { this })
            .register(flutterEngine.dartExecutor.binaryMessenger)
        Haptics.register(this, flutterEngine.dartExecutor.binaryMessenger)
        documents.register(flutterEngine.dartExecutor.binaryMessenger)
        ReminderChannel(applicationContext).register(flutterEngine.dartExecutor.binaryMessenger)
        // Passwordless backup key (WP 1e-05, ADR-0015).
        BackupKeyChannel(this).register(flutterEngine.dartExecutor.binaryMessenger)
        // Home-screen widgets (CEO 2026-12-21).
        WidgetChannel(applicationContext).register(flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onNewIntent(intent: Intent) {
        // Kasho already open: Dart takes the tap when it resumes.
        WidgetChannel.noteLaunch(intent)
        super.onNewIntent(intent)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // The screen is gone: alerts that arrive now are drained by a
        // background run (ADR-0013 section 5), not by a stale listener.
        CaptureEvents.sink = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NotifyPermission.REQUEST) NotifyPermission.answer(this)
    }

    /**
     * Asks for the screen's fastest mode at the current resolution (CEO
     * 2026-12-16: 120 Hz on the S26 Ultra). Without it Samsung keeps apps
     * that don't ask at 60 Hz. The system may still lower it (battery
     * saver, Smooth motion off), which is the user's choice.
     */
    private fun preferHighestRefreshRate() {
        val display: Display = (
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display
            else @Suppress("DEPRECATION") windowManager.defaultDisplay
        ) ?: return
        val current = display.mode
        val best = display.supportedModes
            .filter {
                it.physicalWidth == current.physicalWidth &&
                    it.physicalHeight == current.physicalHeight
            }
            .maxByOrNull { it.refreshRate } ?: return
        window.attributes = window.attributes.also {
            it.preferredDisplayModeId = best.modeId
        }
    }
}
