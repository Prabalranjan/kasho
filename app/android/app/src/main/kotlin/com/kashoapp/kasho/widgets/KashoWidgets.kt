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

    fun save(context: Context, json: String) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putString(KEY, json).apply()
    }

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

    fun draw(context: Context, manager: AppWidgetManager, id: Int, size: WidgetSize) {
        try {
            manager.updateAppWidget(id, render(context, size))
        } catch (e: Exception) {
            // A widget that can't draw never takes the app down.
        }
    }

    private fun render(context: Context, size: WidgetSize): RemoteViews {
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

        val data = load(context)
        val fresh = data != null && data.optString("day") == todayIso()
        val used = if (fresh) data!!.optDouble("used", 0.0).toFloat() else 1f
        val fuel = if (fresh) blend(fuelShade(used), p.accent, 0.15f) else withAlpha(p.text, 0x40)
        val tankW = if (size == WidgetSize.OVERVIEW) 44 else 34
        val tankH = if (size == WidgetSize.OVERVIEW) 78 else 60
        v.setImageViewBitmap(R.id.tank, tank(tankW, tankH, density, if (fresh) used else 1f, fuel, p))

        fun text(id: Int, value: String?, secondary: Boolean = false) {
            v.setTextViewText(id, value ?: "")
            v.setTextColor(id, if (secondary) p.secondary else p.text)
        }

        if (!fresh) {
            // A new day (or nothing yet): no stale number is ever shown.
            text(R.id.label, if (data == null || data.optString("day").isEmpty()) "Kasho" else "New day", true)
            text(R.id.big, if (data == null || data.optString("day").isEmpty()) "Set up" else "Tap to see")
            text(R.id.sub, "Open Kasho for today’s limit", true)
            if (size != WidgetSize.TODAY) {
                v.setViewVisibility(R.id.week_block, View.GONE)
            }
            if (size == WidgetSize.OVERVIEW) v.setViewVisibility(R.id.stats, View.GONE)
            return v
        }
        val d = data!!
        text(R.id.label, "Left today", true)
        text(R.id.big, d.optString("leftToday"))
        text(
            R.id.sub,
            when {
                d.optBoolean("overToday") -> "Over today’s limit"
                size == WidgetSize.TODAY -> "Spent ${d.optString("spentToday")}"
                else -> "Spent ${d.optString("spentToday")} of ${d.optString("limit")}"
            },
            true,
        )
        if (size != WidgetSize.TODAY) {
            v.setViewVisibility(R.id.week_block, View.VISIBLE)
            text(R.id.week_label, "This week", true)
            text(R.id.week_total, d.optString("weekTotal"))
            v.setImageViewBitmap(R.id.week_bars, weekBars(d, density, fuel, p, size))
        }
        if (size == WidgetSize.OVERVIEW) {
            v.setViewVisibility(R.id.stats, View.VISIBLE)
            val days = d.optInt("daysToSalary")
            text(R.id.salary_label, "Salary in", true)
            text(R.id.salary_value, if (days == 1) "1 day" else "$days days")
            text(R.id.month_label, "Left this month", true)
            text(R.id.month_value, d.optString("monthLeft"))
            text(R.id.bill_label, "Next bill", true)
            text(R.id.bill_value, d.optString("nextBill").takeIf { it.isNotEmpty() && it != "null" } ?: "None due")
        }
        return v
    }

    private fun launch(context: Context, action: String?, code: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            this.action = action ?: Intent.ACTION_MAIN
            if (action == null) addCategory(Intent.CATEGORY_LAUNCHER)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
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

    /** This week, Monday to Sunday: a bar per day, today in the fuel shade. */
    private fun weekBars(d: JSONObject, density: Float, fuel: Int, p: Palette, size: WidgetSize): Bitmap {
        val wDp = if (size == WidgetSize.OVERVIEW) 300 else 160
        val hDp = if (size == WidgetSize.OVERVIEW) 60 else 46
        val w = (wDp * density).toInt()
        val h = (hDp * density).toInt()
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        val bars = d.optJSONArray("weekBars")
        val letters = d.optJSONArray("weekLetters")
        val today = d.optInt("todayIndex", -1)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val label = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 10f * density
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val labelH = 13f * density
        val slot = w / 7f
        val barW = slot * 0.42f
        val maxH = h - labelH - 2f * density
        for (i in 0 until 7) {
            val cx = slot * i + slot / 2
            val value = bars?.optDouble(i, -1.0)?.toFloat() ?: -1f
            if (value < 0f) {
                paint.color = withAlpha(p.text, 0x40)
                c.drawCircle(cx, maxH - 2f * density, 1.6f * density, paint)
            } else {
                val bh = maxOf(maxH * value, 2.5f * density)
                paint.color = if (i == today) fuel else withAlpha(p.text, 0x80)
                c.drawRoundRect(
                    RectF(cx - barW / 2, maxH - bh, cx + barW / 2, maxH),
                    barW / 2, barW / 2, paint,
                )
            }
            label.color = if (i == today) p.text else withAlpha(p.text, 0x99)
            c.drawText(letters?.optString(i) ?: "", cx, h - 2f * density, label)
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
