package com.kashoapp.kasho.reminders

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import java.util.Calendar

/**
 * The daily reminders' alarms (WP 1e-03). Inexact on purpose
 * (setAndAllowWhileIdle, no exact-alarm permission): a reminder a few
 * minutes late is fine. Each alarm is armed for its next time, re-armed when
 * it fires and after a reboot or an app update. Only the on/off choice and
 * the two times are kept here, never an amount.
 */
object ReminderScheduler {
    const val ACTION_FIRE = "com.kashoapp.kasho.action.REMINDER"
    const val EXTRA_KIND = "kind"
    const val MORNING = "morning"
    const val NIGHT = "night"

    private const val PREFS = "kasho_reminders"
    private const val ENABLED = "enabled"
    private const val DEFAULT_MORNING = 8 * 60 + 30
    private const val DEFAULT_NIGHT = 21 * 60 + 30
    private const val MINUTE_MS = 60_000L

    /** Saves the choice and arms or cancels both alarms. */
    fun configure(context: Context, enabled: Boolean, morning: Int, night: Int) {
        prefs(context).edit()
            .putBoolean(ENABLED, enabled)
            .putInt(MORNING, morning)
            .putInt(NIGHT, night)
            .apply()
        arm(context)
    }

    /** Arms both alarms when reminders are on (boot, update), else cancels. */
    fun arm(context: Context) {
        if (!prefs(context).getBoolean(ENABLED, false)) {
            cancel(context)
            return
        }
        armOne(context, MORNING)
        armOne(context, NIGHT)
    }

    /** Arms the [kind] alarm for its next time, if reminders are on. */
    fun armOne(context: Context, kind: String) {
        val p = prefs(context)
        if (!p.getBoolean(ENABLED, false)) return
        val minutes = p.getInt(kind, if (kind == MORNING) DEFAULT_MORNING else DEFAULT_NIGHT)
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        alarms.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            nextAt(minutes, System.currentTimeMillis()),
            intent(context, kind),
        )
    }

    /** Cancels both alarms. */
    fun cancel(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        alarms.cancel(intent(context, MORNING))
        alarms.cancel(intent(context, NIGHT))
    }

    /**
     * The next moment at [minutes] after midnight, device time, after [now]
     * (a time less than a minute away counts as tomorrow, so an alarm that
     * just fired is never armed again for the same day).
     */
    fun nextAt(minutes: Int, now: Long): Long {
        val c = Calendar.getInstance()
        c.timeInMillis = now
        c.set(Calendar.HOUR_OF_DAY, minutes / 60)
        c.set(Calendar.MINUTE, minutes % 60)
        c.set(Calendar.SECOND, 0)
        c.set(Calendar.MILLISECOND, 0)
        if (c.timeInMillis <= now + MINUTE_MS) c.add(Calendar.DAY_OF_YEAR, 1)
        return c.timeInMillis
    }

    private fun intent(context: Context, kind: String): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            if (kind == MORNING) 4301 else 4302,
            Intent(context, ReminderReceiver::class.java)
                .setAction(ACTION_FIRE)
                .putExtra(EXTRA_KIND, kind),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
