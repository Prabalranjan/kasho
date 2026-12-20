package com.kashoapp.kasho.capture

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * Alerts the listener drops before Dart sees them (WP 1e-04, ADR-0012
 * section 11): OTPs, and payment-like alerts from apps Kasho doesn't read.
 * Only the time, the app's package and the reason are kept, never the text,
 * for two days, so Automatic tracking can say "2 skipped (OTP)". Reasons
 * match Dart's `SeenOutcome` names.
 */
object CaptureSeen {
    private const val PREFS = "kasho_capture_seen"
    private const val ITEMS = "items"
    private const val KEEP_MS = 2L * 24 * 60 * 60 * 1000
    private const val MAX = 300

    const val OTP = "otp"
    const val OTHER_APP = "otherApp"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Records one dropped alert; the same [key] is recorded once. */
    @Synchronized
    fun add(context: Context, key: String, time: Long, pkg: String, reason: String) {
        val now = System.currentTimeMillis()
        val kept = read(context).filter { now - it.optLong("t") < KEEP_MS }
        if (kept.any { it.optString("k") == key }) return
        val all = (kept + JSONObject().put("k", key).put("t", time).put("p", pkg).put("r", reason))
            .takeLast(MAX)
        val array = JSONArray()
        all.forEach { array.put(it) }
        prefs(context).edit().putString(ITEMS, array.toString()).apply()
    }

    /** Everything recorded in the last two days, as maps for Dart. */
    @Synchronized
    fun all(context: Context): List<Map<String, Any>> {
        val now = System.currentTimeMillis()
        return read(context)
            .filter { now - it.optLong("t") < KEEP_MS }
            .map {
                mapOf(
                    "k" to it.optString("k"),
                    "t" to it.optLong("t"),
                    "p" to it.optString("p"),
                    "r" to it.optString("r"),
                )
            }
    }

    fun clear(context: Context) {
        prefs(context).edit().clear().apply()
    }

    private fun read(context: Context): List<JSONObject> = try {
        val array = JSONArray(prefs(context).getString(ITEMS, "[]") ?: "[]")
        (0 until array.length()).mapNotNull { array.optJSONObject(it) }
    } catch (e: Exception) {
        emptyList()
    }
}
