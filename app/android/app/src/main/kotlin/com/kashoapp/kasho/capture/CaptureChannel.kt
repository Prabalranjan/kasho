package com.kashoapp.kasho.capture

import android.Manifest
import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.provider.Telephony
import android.service.notification.NotificationListenerService
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/**
 * Method and event channels behind lib/platform/notification_bridge.dart
 * (ADR-0012). Channel names must match the Dart side.
 */
class CaptureChannel(
    private val context: Context,
    /** On the headless engine of a background run (ADR-0013 section 5). */
    private val background: Boolean = false,
    /** The visible activity, for the notification permission prompt. */
    private val activity: (() -> Activity?)? = null,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, METHODS).setMethodCallHandler(this)
        EventChannel(messenger, EVENTS).setStreamHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "pending" -> result.success(
                    // A background run owns the queue until it ends; then the
                    // screen is told to drain (BackgroundCapture.finish).
                    if (!background && BackgroundCapture.running) {
                        emptyList()
                    } else {
                        SecureStore.queue(context).readAll().map(::toMap)
                    },
                )
                "notify" -> {
                    val args = call.arguments as? Map<*, *>
                    result.success(
                        SpendNotifier.post(
                            context,
                            args?.get("title") as? String ?: "Kasho",
                            args?.get("text") as? String ?: "",
                            args?.get("publicText") as? String ?: "Kasho",
                        ),
                    )
                }
                "canNotify" -> result.success(SpendNotifier.canNotify(context))
                "requestNotifyPermission" -> requestNotifyPermission(result)
                "acknowledge" -> {
                    val ids = (call.arguments as? List<*>)?.filterIsInstance<String>()?.toSet()
                    if (ids != null) SecureStore.queue(context).remove(ids)
                    result.success(null)
                }
                "isAccessGranted" -> result.success(accessGranted())
                "rescan" -> {
                    // In-app Refresh: re-read the shade if bound, else accessGranted()
                    // requests a rebind; Dart sees connected=false and says so
                    // (onListenerConnected then re-reads it).
                    val listener = KashoNotificationListener.current
                    if (listener != null) {
                        listener.rescan()
                        result.success(true)
                    } else {
                        result.success(accessGranted())
                    }
                }
                "trackingInfo" -> result.success(
                    mapOf(
                        "connected" to (KashoNotificationListener.current != null),
                        "maker" to Build.MANUFACTURER,
                        "sdk" to Build.VERSION.SDK_INT,
                        "smsApp" to smsAppName(),
                    ),
                )
                "openAccessSettings" -> {
                    openAccessSettings()
                    result.success(null)
                }
                "isBatteryOptimised" -> {
                    val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
                    result.success(!pm.isIgnoringBatteryOptimizations(context.packageName))
                }
                "openBatterySettings" -> {
                    // App info: Samsung shows Battery -> Unrestricted there.
                    start(
                        Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:${context.packageName}"),
                        ),
                    )
                    result.success(null)
                }
                "setSampleInboxEnabled" -> {
                    CaptureFlags.setSampleInboxEnabled(context, call.arguments == true)
                    result.success(null)
                }
                "sampleInbox" -> result.success(
                    if (CaptureFlags.sampleInboxEnabled(context)) {
                        SecureStore.inbox(context).readAll().map(::toMap)
                    } else {
                        emptyList()
                    },
                )
                "unlistedPackages" -> result.success(CaptureFlags.unlistedPackages(context))
                "listenerSeen" -> result.success(CaptureSeen.all(context))
                "share" -> result.success(share(call.arguments as? String ?: ""))
                "clearSampleInbox" -> {
                    SecureStore.inbox(context).clear()
                    result.success(null)
                }
                "eraseAll" -> {
                    SecureStore.queue(context).clear()
                    SecureStore.inbox(context).clear()
                    CaptureFlags.clear(context)
                    CaptureSeen.clear(context)
                    CaptureCrypto.deleteKey()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            // The message is generic on purpose: no notification data.
            result.error("capture", "Capture storage error", null)
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        if (!background) CaptureEvents.sink = events
    }

    override fun onCancel(arguments: Any?) {
        if (!background) CaptureEvents.sink = null
    }

    /**
     * Android 13+ asks the user once; the answer comes back through
     * MainActivity.onRequestPermissionsResult. Older Android: whether
     * notifications are on for Kasho.
     */
    private fun requestNotifyPermission(result: MethodChannel.Result) {
        if (SpendNotifier.canNotify(context)) return result.success(true)
        val host = activity?.invoke()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || host == null) {
            return result.success(false)
        }
        NotifyPermission.pending?.success(false)
        NotifyPermission.pending = result
        host.requestPermissions(
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            NotifyPermission.REQUEST,
        )
    }

    private val component = ComponentName(context, KashoNotificationListener::class.java)

    private fun accessGranted(): Boolean {
        val enabled = Settings.Secure.getString(
            context.contentResolver,
            "enabled_notification_listeners",
        ) ?: ""
        val granted = enabled.split(':').any {
            ComponentName.unflattenFromString(it) == component
        }
        if (granted) {
            // Re-bind a listener Android unbound (Samsung battery limits).
            try {
                NotificationListenerService.requestRebind(component)
            } catch (e: Exception) {
                // Already bound.
            }
        }
        return granted
    }

    private fun smsAppName(): String? = try {
        val pkg = Telephony.Sms.getDefaultSmsPackage(context)
        val pm = context.packageManager
        pkg?.let { pm.getApplicationLabel(pm.getApplicationInfo(it, 0)).toString() }
    } catch (e: Exception) {
        null
    }

    private fun openAccessSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val detail = Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
                .putExtra(
                    Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                    component.flattenToString(),
                )
            if (start(detail)) return
        }
        start(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
    }

    /**
     * "Help Kasho read this": the Android share sheet with the anonymised
     * wording Dart already showed the user (WP 1e-04). No plugin; the user
     * picks the app, which is the only way it leaves the phone.
     */
    private fun share(text: String): Boolean {
        if (text.isBlank()) return false
        val send = Intent(Intent.ACTION_SEND)
            .setType("text/plain")
            .putExtra(Intent.EXTRA_SUBJECT, "Kasho couldn't read this alert")
            .putExtra(Intent.EXTRA_TEXT, text)
        return start(Intent.createChooser(send, "Help Kasho read this"))
    }

    private fun start(intent: Intent): Boolean = try {
        context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (e: Exception) {
        false
    }

    private fun toMap(item: JSONObject): Map<String, Any?> = mapOf(
        "id" to item.optString("id"),
        "package" to item.optString("package"),
        "title" to item.optString("title"),
        "text" to item.optString("text"),
        "postedAt" to item.optLong("postedAt"),
        "key" to item.optString("key").ifEmpty { null },
    )

    companion object {
        const val METHODS = "com.kashoapp.kasho/capture"
        const val EVENTS = "com.kashoapp.kasho/capture/events"
    }
}

/** The open notification-permission request, answered by MainActivity. */
object NotifyPermission {
    const val REQUEST = 4202

    var pending: MethodChannel.Result? = null

    /** Delivers the user's answer to Dart. */
    fun answer(context: android.content.Context) {
        pending?.success(SpendNotifier.canNotify(context))
        pending = null
    }
}
