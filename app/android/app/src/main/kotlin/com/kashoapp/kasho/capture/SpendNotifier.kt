package com.kashoapp.kasho.capture

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import com.kashoapp.kasho.MainActivity
import com.kashoapp.kasho.R

/**
 * Posts spend alerts on the "Spending alerts" channel (ADR-0013 section 4)
 * and the daily reminders on "Daily reminders" (WP 1e-03) without a plugin.
 * The full text (with amounts) shows only when the phone is unlocked; the
 * lock screen gets a public version without amounts. A tap opens Kasho.
 * Nothing is logged.
 */
object SpendNotifier {
    /** A channel Kasho posts on; each keeps its own one notification. */
    class Channel(
        val id: String,
        val name: String,
        val description: String,
        val notificationId: Int,
    )

    /** Spend alerts (ADR-0013). */
    val SPEND = Channel(
        "spend_alerts",
        "Spending alerts",
        "Big payments and how much of today's limit is used",
        4201,
    )

    /** Morning and night reminders (WP 1e-03). */
    val REMINDERS = Channel(
        "daily_reminders",
        "Daily reminders",
        "Today's limit in the morning, how the day went at night",
        4203,
    )

    /** Whether Kasho may post (Android 13+ asks; the user can block it). */
    fun canNotify(context: Context): Boolean {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return false
        if (!manager.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) return false
        return true
    }

    /** Posts (or replaces) the alert; false when it may not be posted. */
    fun post(
        context: Context,
        title: String,
        text: String,
        publicText: String,
        channel: Channel = SPEND,
    ): Boolean {
        if (!canNotify(context)) return false
        val manager = context.getSystemService(NotificationManager::class.java) ?: return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(channel.id, channel.name, NotificationManager.IMPORTANCE_DEFAULT)
                    .apply {
                        description = channel.description
                        lockscreenVisibility = Notification.VISIBILITY_PRIVATE
                    },
            )
        }
        val open = PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val public = builder(context, channel)
            .setContentTitle("Kasho")
            .setContentText(publicText)
            .build()
        val notification = builder(context, channel)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPublicVersion(public)
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        return try {
            manager.notify(channel.notificationId, notification)
            true
        } catch (e: SecurityException) {
            false
        }
    }

    @Suppress("DEPRECATION")
    private fun builder(context: Context, channel: Channel): Notification.Builder =
        (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channel.id)
        } else {
            Notification.Builder(context)
        }).setSmallIcon(R.drawable.ic_stat_kasho)
}
