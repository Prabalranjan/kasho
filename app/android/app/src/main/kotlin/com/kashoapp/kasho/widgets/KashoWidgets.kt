package com.kashoapp.kasho.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.view.View
import android.widget.RemoteViews
import com.kashoapp.kasho.MainActivity
import com.kashoapp.kasho.R
import org.json.JSONObject
import java.util.Calendar
import kotlin.math.min

/** The three widget sizes (CEO 2026-12-21); the user places any of them. */
enum class WidgetSize { TODAY, DAY_WEEK, OVERVIEW }

/** Base provider: draws its size from the data Kasho last sent. */
abstract class KashoWidgetProvider(private val size: WidgetSize) : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == KashoWidgets.ACTION_EYE) {
            // The count-up outlives onReceive: keep the receiver alive.
            val pending = goAsync()
            KashoWidgets.toggleEye(context) { pending.finish() }
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) KashoWidgets.draw(context, manager, id, size)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) {
        KashoWidgets.draw(context, manager, id, size)
    }
}

/** Kasho Today, 2×2: the tank, left today, spent today. */
class TodayWidget : KashoWidgetProvider(WidgetSize.TODAY)

/** Kasho Day & Week, 4×2: today, this week's bars, + Add spend. */
class DayWeekWidget : KashoWidgetProvider(WidgetSize.DAY_WEEK)

/** Kasho Overview, 4×4: everything, days to salary, month left, next bill. */
class OverviewWidget : KashoWidgetProvider(WidgetSize.OVERVIEW)

/**
 * Renders the widgets: see-through glass tinted from the wallpaper's
 * colours (Android 12+), Kasho's fuel tank, and display text sent from Dart.
 */
object KashoWidgets {
    private const val PREFS = "kasho_widgets"
    private const val KEY = "data"

    // Kasho's fuel shades (KashoTokens.tankPlenty … tankLow, fuelShade).
    private const val PLENTY = 0xFF9ED9B4.toInt()
    private const val HALF = 0xFFF3E08F.toInt()
    private const val WARM = 0xFFF4BE85.toInt()
    private const val LOW = 0xFFF0A3A3.toInt()

    // The card lets a hint of the wallpaper through, like the system's.
    private const val CARD_ALPHA = 0xF2

    /** The eye on every widget: shows or hides the amounts. */
    const val ACTION_EYE = "com.kashoapp.kasho.WIDGET_EYE"
    private const val EYE = "eye"
    private const val SETTING = "setting_shown"

    /**
     * Keeps [json] for drawing. When the user changes "Show amounts on
     * widgets" in Kasho, the eye follows it; otherwise the eye stays as the
     * user last tapped it.
     */
    fun save(context: Context, json: String) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val setting = try {
            JSONObject(json).optBoolean("shown", false)
        } catch (e: Exception) {
            false
        }
        val edit = prefs.edit().putString(KEY, json)
        if (!prefs.contains(SETTING) || prefs.getBoolean(SETTING, false) != setting) {
            edit.putBoolean(SETTING, setting).putBoolean(EYE, setting)
        }
        edit.apply()
    }

    /** One background thread for widget drawing, in order. */
    val worker: java.util.concurrent.ExecutorService =
        java.util.concurrent.Executors.newSingleThreadExecutor()

    /**
     * The eye: hides the amounts, or shows them counting up from zero like
     * the app's refill (CEO 2026-12-21). Only the numbers change between
     * frames, so the launcher redraws nothing else.
     */
    fun toggleEye(context: Context, done: () -> Unit = {}) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val open = !prefs.getBoolean(EYE, false)
        prefs.edit().putBoolean(EYE, open).commit()
        worker.execute {
            try {
                if (open) countUp(context)
                refreshAll(context)
            } catch (e: Exception) {
                // A widget that can't draw never breaks anything.
            } finally {
                done()
            }
        }
    }

    private const val FRAMES = 12
    private const val FRAME_MS = 40L

    private fun countUp(context: Context) {
        val data = load(context) ?: return
        if (data.optString("day") != todayIso() || !data.has("rupees")) return
        val r = data.getJSONObject("rupees")
        val manager = AppWidgetManager.getInstance(context)
        val placed = listOf(
            TodayWidget::class.java to WidgetSize.TODAY,
            DayWeekWidget::class.java to WidgetSize.DAY_WEEK,
            OverviewWidget::class.java to WidgetSize.OVERVIEW,
        ).flatMap { (cls, size) ->
            manager.getAppWidgetIds(ComponentName(context, cls)).map { it to size }
        }
        if (placed.isEmpty()) return
        val white = Color.WHITE
        for (f in 1..FRAMES) {
            val t = f.toFloat() / FRAMES
            val k = 1 - (1 - t) * (1 - t) * (1 - t) // ease out
            fun n(key: String) = "₹" + indian((r.optLong(key) * k).toLong())
            for ((id, size) in placed) {
                val layout = when (size) {
                    WidgetSize.TODAY -> R.layout.widget_today
                    WidgetSize.DAY_WEEK -> R.layout.widget_day_week
                    WidgetSize.OVERVIEW -> R.layout.widget_overview
                }
                val v = RemoteViews(context.packageName, layout)
                v.setImageViewResource(R.id.eye, R.drawable.ic_widget_eye)
                v.setTextViewText(R.id.big, n("leftToday"))
                if (!data.optBoolean("overToday")) {
                    val sub = if (size == WidgetSize.TODAY) "Spent ${n("spentToday")}"
                    else "Spent ${n("spentToday")} of ${n("limit")}"
                    v.setTextViewText(R.id.sub, boldAmounts(sub, white))
                }
                if (size != WidgetSize.TODAY) v.setTextViewText(R.id.week_total, n("weekTotal"))
                if (size == WidgetSize.OVERVIEW) v.setTextViewText(R.id.month_value, n("monthLeft"))
                manager.partiallyUpdateAppWidget(id, v)
            }
            Thread.sleep(FRAME_MS)
        }
    }

    /** [n] grouped the Indian way: 1,23,456. */
    private fun indian(n: Long): String {
        val s = n.toString()
        if (s.length <= 3) return s
        val last = s.takeLast(3)
        val rest = s.dropLast(3).reversed().chunked(2).joinToString(",").reversed()
        return "$rest,$last"
    }

    private fun eyeOpen(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean(EYE, false)

    fun refreshAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val kinds = listOf(
            TodayWidget::class.java to WidgetSize.TODAY,
            DayWeekWidget::class.java to WidgetSize.DAY_WEEK,
            OverviewWidget::class.java to WidgetSize.OVERVIEW,
        )
        for ((cls, size) in kinds) {
            for (id in manager.getAppWidgetIds(ComponentName(context, cls))) {
                draw(context, manager, id, size)
            }
        }
    }

    private fun load(context: Context): JSONObject? = try {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY, null)?.let { JSONObject(it) }
    } catch (e: Exception) {
        null
    }

    private fun todayIso(): String {
        val c = Calendar.getInstance()
        return "%04d-%02d-%02d".format(
            c.get(Calendar.YEAR),
            c.get(Calendar.MONTH) + 1,
            c.get(Calendar.DAY_OF_MONTH),
        )
    }

    /**
     * The card's colours (CEO 2026-12-21: like the phone's own widgets): a
     * deep shade of the wallpaper's main colour on Android 12+, white text.
     */
    private class Palette(context: Context) {
        val accent: Int
        val card: Int
        val text = Color.WHITE

        init {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                accent = context.getColor(android.R.color.system_accent1_200)
                card = blend(
                    context.getColor(android.R.color.system_accent1_800),
                    context.getColor(android.R.color.system_neutral1_900),
                    0.35f,
                )
            } else {
                accent = PLENTY
                card = 0xFF1B2A55.toInt()
            }
        }

        val edge get() = withAlpha(Color.WHITE, 0x59)
        val secondary get() = withAlpha(text, 0xB3)
    }

    /** What each placed widget last showed: an identical redraw is
     *  skipped, so the launcher never animates a change that isn't one. */
    private val shown = HashMap<Int, String>()

    fun draw(context: Context, manager: AppWidgetManager, id: Int, size: WidgetSize) {
        try {
            val options = manager.getAppWidgetOptions(id)
            val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
                .takeIf { it > 0 } ?: if (size == WidgetSize.TODAY) 170 else 350
            // Portrait height on a phone.
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
                .takeIf { it > 0 } ?: if (size == WidgetSize.OVERVIEW) 350 else 170
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val key = listOf(
                prefs.getString(KEY, ""),
                eyeOpen(context),
                width,
                height,
                todayIso(),
                // A new wallpaper changes the card's colour.
                Palette(context).card,
            ).joinToString("|")
            synchronized(shown) {
                if (shown[id] == key) return
                shown[id] = key
            }
            manager.updateAppWidget(id, render(context, size, width, height))
        } catch (e: Exception) {
            // A widget that can't draw never takes the app down.
        }
    }

    private fun render(context: Context, size: WidgetSize, widthDp: Int, heightDp: Int): RemoteViews {
        val layout = when (size) {
            WidgetSize.TODAY -> R.layout.widget_today
            WidgetSize.DAY_WEEK -> R.layout.widget_day_week
            WidgetSize.OVERVIEW -> R.layout.widget_overview
        }
        val v = RemoteViews(context.packageName, layout)
        val p = Palette(context)
        val density = min(context.resources.displayMetrics.density, 2.5f)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            v.setColorStateList(R.id.glass, "setImageTintList", ColorStateList.valueOf(p.card))
        } else {
            v.setInt(R.id.glass, "setColorFilter", p.card)
        }
        v.setInt(R.id.glass, "setImageAlpha", CARD_ALPHA)
        v.setOnClickPendingIntent(R.id.root, launch(context, null, 0))
        if (size != WidgetSize.TODAY) {
            v.setOnClickPendingIntent(
                R.id.add,
                launch(context, WidgetChannel.ACTION_ADD_SPEND, 1),
            )
            v.setTextColor(R.id.add, p.text)
        }

        val shown = eyeOpen(context)
        v.setImageViewResource(
            R.id.eye,
            if (shown) R.drawable.ic_widget_eye else R.drawable.ic_widget_eye_off,
        )
        v.setOnClickPendingIntent(R.id.eye, eye(context, size))

        val data = load(context)
        // Data from an older Kasho (no plain/masked amounts) waits for the
        // app like a new day does.
        val fresh = data != null && data.optString("day") == todayIso() &&
            data.has("masked")
        val used = if (fresh) data!!.optDouble("used", 0.0).toFloat() else 1f
        val fuel = if (fresh) blend(fuelShade(used), p.accent, 0.15f) else withAlpha(p.text, 0x40)
        val tankW = when (size) { WidgetSize.TODAY -> 22; WidgetSize.DAY_WEEK -> 28; else -> 38 }
        val tankH = when (size) { WidgetSize.TODAY -> 40; WidgetSize.DAY_WEEK -> 50; else -> 68 }
        v.setImageViewBitmap(R.id.tank, tank(tankW, tankH, density, if (fresh) used else 1f, fuel, p))

        fun text(id: Int, value: String?, secondary: Boolean = false) {
            v.setTextViewText(id, boldAmounts(value ?: "", p.text))
            v.setTextColor(id, if (secondary) p.secondary else p.text)
        }

        if (!fresh) {
            // A new day (or nothing yet): no stale number is ever shown.
            val never = data == null || data.optString("day").isEmpty()
            text(R.id.label, if (never) "Kasho" else "New day", true)
            text(R.id.big, if (never) "Set up" else "Tap to see")
            text(R.id.sub, "Open Kasho for today’s limit", true)
            text(
                R.id.message,
                if (never) "Set me up and I’ll keep today’s money in view."
                else "A fresh day. Open Kasho and I’ll fill your tank.",
            )
            if (size != WidgetSize.TODAY) {
                text(R.id.week_label, "Last 7 days", true)
                text(R.id.week_total, "")
                v.setImageViewBitmap(R.id.week_bars, weekBars(null, density, fuel, p, size, widthDp, heightDp))
            }
            if (size == WidgetSize.OVERVIEW) v.setViewVisibility(R.id.stats, View.GONE)
            return v
        }
        val d = data!!
        val a = d.optJSONObject(if (shown) "plain" else "masked") ?: JSONObject()
        text(R.id.label, "Left today", true)
        text(R.id.big, a.optString("leftToday"))
        text(
            R.id.sub,
            when {
                d.optBoolean("overToday") -> "Over today’s limit"
                size == WidgetSize.TODAY -> "Spent ${a.optString("spentToday")}"
                else -> "Spent ${a.optString("spentToday")} of ${a.optString("limit")}"
            },
            true,
        )
        text(R.id.message, a.optString("message"))
        if (size != WidgetSize.TODAY) {
            text(R.id.week_label, "Last 7 days", true)
            text(R.id.week_total, a.optString("weekTotal"))
            v.setImageViewBitmap(R.id.week_bars, weekBars(d, density, fuel, p, size, widthDp, heightDp))
        }
        if (size == WidgetSize.OVERVIEW) {
            v.setViewVisibility(R.id.stats, View.VISIBLE)
            val days = d.optInt("daysToSalary")
            text(R.id.salary_label, "Salary in", true)
            text(R.id.salary_value, if (days == 1) "1 day" else "$days days")
            text(R.id.month_label, "Left this month", true)
            text(R.id.month_value, a.optString("monthLeft"))
            text(R.id.bill_label, "Next bill", true)
            text(R.id.bill_value, d.optString("nextBill").takeIf { it.isNotEmpty() && it != "null" } ?: "None due")
        }
        return v
    }

    private val amount = Regex("₹\\s?(?:[0-9][0-9,]*(?:\\.[0-9]+)?|••••)")

    /** [text] with every amount bold and in full white (CEO 2026-12-21). */
    private fun boldAmounts(text: String, color: Int): CharSequence {
        val out = SpannableString(text)
        for (m in amount.findAll(text)) {
            val end = m.range.last + 1
            out.setSpan(StyleSpan(Typeface.BOLD), m.range.first, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            out.setSpan(ForegroundColorSpan(color), m.range.first, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
        return out
    }

    private fun eye(context: Context, size: WidgetSize): PendingIntent {
        val cls = when (size) {
            WidgetSize.TODAY -> TodayWidget::class.java
            WidgetSize.DAY_WEEK -> DayWeekWidget::class.java
            WidgetSize.OVERVIEW -> OverviewWidget::class.java
        }
        val intent = Intent(context, cls).setAction(ACTION_EYE)
        return PendingIntent.getBroadcast(
            context,
            10 + size.ordinal,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun launch(context: Context, action: String?, code: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            this.action = action ?: Intent.ACTION_MAIN
            if (action == null) addCategory(Intent.CATEGORY_LAUNCHER)
            // Clear-top + single-top: an open Kasho gets the tap in onNewIntent
            // (bringing the task to front alone would drop it).
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        return PendingIntent.getActivity(
            context,
            code,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    /** Kasho's fuel shade for [used] (the Dart fuelShade, same marks). */
    private fun fuelShade(used: Float): Int {
        val marks = listOf(0.5f to HALF, 0.75f to WARM, 0.9f to LOW)
        var shade = PLENTY
        for ((at, next) in marks) {
            val t = ((used - (at - 0.05f)) / 0.05f).coerceIn(0f, 1f)
            if (t <= 0f) break
            shade = if (used >= at) next else blend(shade, next, t)
        }
        return shade
    }

    /** The tank: a glass capsule holding `1 − used` of its height in fuel. */
    private fun tank(wDp: Int, hDp: Int, density: Float, used: Float, fuel: Int, p: Palette): Bitmap {
        val w = (wDp * density).toInt()
        val h = (hDp * density).toInt()
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        val stroke = 1.5f * density
        val r = w * 0.38f
        val body = RectF(stroke, stroke, w - stroke, h - stroke)
        val shape = Path().apply { addRoundRect(body, r, r, Path.Direction.CW) }
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        // Glass body.
        paint.style = Paint.Style.FILL
        paint.color = withAlpha(p.text, 0x1A)
        c.drawPath(shape, paint)

        // Fuel, clipped to the capsule.
        val level = (1f - used).coerceIn(0f, 1f)
        if (level > 0f) {
            c.save()
            c.clipPath(shape)
            val top = body.bottom - body.height() * level
            paint.color = Color.BLACK
            paint.shader = LinearGradient(
                0f, top, 0f, body.bottom,
                withAlpha(fuel, 0xF0), withAlpha(blend(fuel, Color.BLACK, 0.18f), 0xF0),
                Shader.TileMode.CLAMP,
            )
            c.drawRect(body.left, top, body.right, body.bottom, paint)
            paint.shader = null
            // The surface catches the light.
            paint.color = withAlpha(Color.WHITE, 0x70)
            c.drawRect(body.left, top, body.right, top + 1.5f * density, paint)
            c.restore()
        }

        // Sheen down the left side.
        c.save()
        c.clipPath(shape)
        paint.color = Color.BLACK
        paint.shader = LinearGradient(
            body.left, 0f, body.left + w * 0.45f, 0f,
            withAlpha(Color.WHITE, 0x38), Color.TRANSPARENT,
            Shader.TileMode.CLAMP,
        )
        c.drawRect(body, paint)
        paint.shader = null
        c.restore()

        // Edge.
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = stroke
        paint.color = p.edge
        c.drawPath(shape, paint)
        return bmp
    }

    /**
     * The last seven days, today last: a slim bar per day, today in the
     * fuel shade. Drawn at the widget's own width so nothing is stretched.
     */
    private fun weekBars(
        d: JSONObject?,
        density: Float,
        fuel: Int,
        p: Palette,
        size: WidgetSize,
        widgetWidthDp: Int,
        widgetHeightDp: Int,
    ): Bitmap {
        // The space the bars get: the card less its padding (and, on the
        // 4×2, the left half and the gap).
        val wDp = when (size) {
            WidgetSize.OVERVIEW -> widgetWidthDp - 36
            else -> (widgetWidthDp - 32 - 14) / 2
        }.coerceIn(120, 600)
        // On the 4×2 the bars take the column's height less the header row,
        // the "+ Add spend" pill and the margins.
        val hDp = if (size == WidgetSize.OVERVIEW) 58 else (widgetHeightDp - 32 - 34 - 42 - 20).coerceIn(56, 220)
        val w = (wDp * density).toInt()
        val h = (hDp * density).toInt()
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        val bars = d?.optJSONArray("weekBars")
        val usedList = d?.optJSONArray("weekUsed")
        val letters = d?.optJSONArray("weekLetters")
        val today = d?.optInt("todayIndex", 6) ?: 6
        // Before Kasho sends data: the last seven days' letters, today last.
        val names = (6 downTo 0).map { back ->
            val cal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -back) }
            "SMTWTFS"[cal.get(Calendar.DAY_OF_WEEK) - 1].toString()
        }
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val label = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 12f * density
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        }
        val labelH = 16f * density
        val slot = w / 7f
        val barW = minOf(slot * 0.38f, 12f * density)
        val maxH = h - labelH - 4f * density
        val floor = barW // the smallest bar is a dot as wide as a bar
        for (i in 0 until 7) {
            val cx = slot * i + slot / 2
            val value = (bars?.optDouble(i, 0.0) ?: 0.0).toFloat().coerceIn(0f, 1f)
            val bh = maxOf(maxH * value, floor)
            // A faint track shows the full height, so short days still read.
            paint.color = withAlpha(p.text, 0x14)
            c.drawRoundRect(RectF(cx - barW / 2, 0f, cx + barW / 2, maxH), barW / 2, barW / 2, paint)
            // The tank's colours (CEO 2026-12-21): green when the day was
            // easy, yellow and orange as it filled, red when it went over.
            val dayUsed = (usedList?.optDouble(i, -1.0) ?: -1.0).toFloat()
            paint.color = when {
                i == today -> fuel
                dayUsed < 0f -> withAlpha(p.text, 0x8C)
                else -> blend(fuelShade(dayUsed), p.accent, 0.15f)
            }
            c.drawRoundRect(RectF(cx - barW / 2, maxH - bh, cx + barW / 2, maxH), barW / 2, barW / 2, paint)
            label.color = if (i == today) p.text else withAlpha(p.text, 0x99)
            c.drawText(letters?.optString(i) ?: names[i], cx, h - 2f * density, label)
        }
        return bmp
    }

    private fun withAlpha(color: Int, alpha: Int) =
        (color and 0x00FFFFFF) or (alpha shl 24)

    private fun blend(a: Int, b: Int, t: Float): Int {
        fun ch(shift: Int) =
            (((a shr shift) and 0xFF) * (1 - t) + ((b shr shift) and 0xFF) * t).toInt()
        return (0xFF shl 24) or (ch(16) shl 16) or (ch(8) shl 8) or ch(0)
    }
}
