package com.kashoapp.kasho.capture

import android.app.Notification
import android.content.Context
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.Parcelable
import android.provider.Telephony
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import io.flutter.plugin.common.EventChannel
import org.json.JSONObject
import java.util.UUID
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Reads allow-listed notifications and queues them, encrypted, for Dart
 * (BLUEPRINT section 7.4, ADR-0002, ADR-0012). Runs without the Flutter
 * engine: Android binds it whenever notification access is on, also after a
 * reboot and when the app was swiped away. Never logs notification content.
 */
class KashoNotificationListener : NotificationListenerService() {

    companion object {
        /** The bound listener, or null while Android has it unbound. */
        @Volatile
        var current: KashoNotificationListener? = null
    }

    /**
     * Encryption and file writes run here, one at a time and in arrival
     * order, never on the listener's main thread.
     */
    private val io: ExecutorService = Executors.newSingleThreadExecutor()

    override fun onDestroy() {
        if (current === this) current = null
        io.shutdown()
        super.onDestroy()
    }

    override fun onListenerConnected() {
        current = this
        rescan()
    }

    override fun onListenerDisconnected() {
        if (current === this) current = null
        super.onListenerDisconnected()
    }

    /**
     * Catches up on alerts still in the shade (posted while the listener was
     * not bound, or missed); the queue and Dart's dedup drop anything already
     * seen. Also run from the in-app Refresh button.
     */
    fun rescan() {
        try {
            activeNotifications?.forEach { handle(it) }
        } catch (e: Exception) {
            // Never crash the listener.
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        try {
            handle(sbn)
        } catch (e: Exception) {
            // Never crash the listener.
        }
    }

    /**
     * Kasho Demo only (WP 1f-01): an alert posted from the laptop with
     * `adb shell cmd notification post` reads as a bank SMS, so the launch
     * video films automatic tracking with invented text. The real app
     * (any package not ending in ".demo") never reads the shell.
     */
    private fun demoSource(source: String): String =
        if (source == "com.android.shell" && packageName.endsWith(".demo")) {
            "com.google.android.apps.messaging"
        } else {
            source
        }

    private fun handle(sbn: StatusBarNotification) {
        val n = sbn.notification ?: return
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        if (n.flags and Notification.FLAG_ONGOING_EVENT != 0) return
        val source = demoSource(sbn.packageName ?: return)
        val extras = n.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val dev = CaptureFlags.sampleInboxEnabled(this)

        // The phone's own SMS app counts as one even if it isn't on the list;
        // the prefix tells Dart (CapturePackages.smsPrefix).
        val pkg = when {
            CapturePackages.ALL.contains(source) -> source
            source == defaultSmsApp() -> CapturePackages.SMS_PREFIX + source
            else -> null
        }
        if (pkg == null) {
            val text = textOf(extras)
            val full = "$title\n$text"
            if (dev && CapturePackages.looksFinancial(full)) {
                CaptureFlags.addUnlistedPackage(this, source)
            }
            // Counted (never kept) so Automatic tracking can say an alert
            // came from an app Kasho doesn't read (WP 1e-04).
            if (CapturePackages.looksLikePayment(full) && !CapturePackages.isOtpOnly(full)) {
                seen("$source|${sbn.postTime}", sbn.postTime, source, CaptureSeen.OTHER_APP)
            }
            return
        }

        val items = mutableListOf<JSONObject>()
        for (message in messagesOf(extras, title, sbn.postTime)) {
            val full = "${message.title}\n${message.text}"
            if (!CapturePackages.looksFinancial(full)) continue
            if (CapturePackages.isOtpOnly(full)) {
                // Never queued; only counted, with no text (WP 1e-04).
                seen("$pkg|${message.time}|${full.length}", message.time, pkg, CaptureSeen.OTP)
                continue
            }
            // An SMS app shows the whole conversation under one key, so each
            // message gets its own: Dart reads a shared key as "the app
            // updated the same notification" (ADR-0012 section 4).
            val key = sbn.key ?: ""
            items.add(
                JSONObject()
                    .put("id", UUID.randomUUID().toString())
                    .put("package", pkg)
                    .put("title", message.title)
                    .put("text", message.text)
                    .put("postedAt", message.time)
                    .put("key", if (message.ofConversation) "$key|${message.time}" else key)
                    .put("dedupKey", "$pkg|${message.time}|${full.hashCode()}"),
            )
        }
        if (items.isEmpty()) return
        val context = applicationContext
        io.execute {
            try {
                val queue = SecureStore.queue(context)
                for (item in items) {
                    queue.append(item)
                    val full = "${item.optString("title")}\n${item.optString("text")}"
                    if (dev && !CapturePackages.looksLikeOtp(full)) {
                        SecureStore.inbox(context).append(JSONObject(item.toString()))
                    }
                }
                CaptureEvents.notifyNew()
                // App closed: drain and alert in the background (ADR-0013).
                BackgroundCapture.schedule(context)
            } catch (e: Exception) {
                // Never crash the listener; nothing is logged.
            }
        }
    }

    private fun seen(key: String, time: Long, pkg: String, reason: String) {
        val context = applicationContext
        io.execute {
            try {
                CaptureSeen.add(context, key, time, pkg, reason)
            } catch (e: Exception) {
                // Only the Today count depends on it.
            }
        }
    }

    private fun defaultSmsApp(): String? = try {
        Telephony.Sms.getDefaultSmsPackage(this)
    } catch (e: Exception) {
        null
    }

    private data class Message(
        val title: String,
        val text: String,
        val time: Long,
        val ofConversation: Boolean,
    )

    private fun textOf(extras: Bundle): String =
        (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString() ?: ""

    /**
     * SMS apps use MessagingStyle: each message carries its own time, so a
     * message seen again in a later update keeps its identity (and is
     * dropped as a duplicate). Other apps: the one notification text.
     */
    @Suppress("DEPRECATION")
    private fun messagesOf(extras: Bundle, title: String, postTime: Long): List<Message> {
        val bundles: Array<Parcelable>? = extras.getParcelableArray(Notification.EXTRA_MESSAGES)
        if (bundles != null && bundles.isNotEmpty()) {
            val weekAgo = System.currentTimeMillis() - 7L * 24 * 60 * 60 * 1000
            val list = bundles.mapNotNull { p ->
                val b = p as? Bundle ?: return@mapNotNull null
                val text = b.getCharSequence("text")?.toString() ?: return@mapNotNull null
                val time = b.getLong("time", postTime).takeIf { it > 0 } ?: postTime
                if (time < weekAgo) return@mapNotNull null
                val sender = b.getCharSequence("sender")?.toString() ?: title
                Message(sender, text, time, ofConversation = true)
            }
            if (list.isNotEmpty()) return list
        }
        return listOf(Message(title, textOf(extras), postTime, ofConversation = false))
    }
}

/** Live "something was queued" signal to Dart while the app is open. */
object CaptureEvents {
    @Volatile
    var sink: EventChannel.EventSink? = null

    private val main = Handler(Looper.getMainLooper())

    fun notifyNew() {
        main.post { sink?.success("new") }
    }
}

/** Developer-only switches, set by Dart (`KASHO_DEV` builds). */
object CaptureFlags {
    private const val PREFS = "kasho_capture"
    private const val INBOX = "sample_inbox_enabled"
    private const val UNLISTED = "unlisted_packages"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun sampleInboxEnabled(context: Context): Boolean = prefs(context).getBoolean(INBOX, false)

    fun setSampleInboxEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(INBOX, enabled).apply()
        if (!enabled) {
            SecureStore.inbox(context).clear()
            prefs(context).edit().remove(UNLISTED).apply()
        }
    }

    fun unlistedPackages(context: Context): List<String> =
        prefs(context).getStringSet(UNLISTED, emptySet())?.sorted() ?: emptyList()

    fun addUnlistedPackage(context: Context, pkg: String) {
        val now = prefs(context).getStringSet(UNLISTED, emptySet())?.toMutableSet() ?: mutableSetOf()
        if (now.add(pkg)) prefs(context).edit().putStringSet(UNLISTED, now).apply()
    }

    fun clear(context: Context) {
        prefs(context).edit().clear().apply()
    }
}
