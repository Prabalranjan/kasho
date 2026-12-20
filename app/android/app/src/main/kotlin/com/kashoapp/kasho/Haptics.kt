package com.kashoapp.kasho

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The refill vibration (CEO 2026-12-18): a soft rise with fine ticks that
 * grow, played on the phone's vibration motor. Android 11+ composes it from
 * the motor's own primitives (crisp on Samsung's linear motor); Android 8-10
 * ramps the amplitude. Returns false when neither is possible, so Dart plays
 * a light tap instead.
 */
object Haptics {
    private const val CHANNEL = "com.kashoapp.kasho/haptics"

    fun register(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "rise" -> result.success(
                    try {
                        rise(app, (call.arguments as? Number)?.toLong() ?: 1400L)
                    } catch (e: Exception) {
                        false
                    },
                )
                else -> result.notImplemented()
            }
        }
    }

    private fun vibrator(context: Context): Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }

    private fun rise(context: Context, ms: Long): Boolean {
        val v = vibrator(context) ?: return false
        if (!v.hasVibrator()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            v.areAllPrimitivesSupported(
                VibrationEffect.Composition.PRIMITIVE_SLOW_RISE,
                VibrationEffect.Composition.PRIMITIVE_TICK,
            )
        ) {
            val ticks = 7
            val gap = ((ms - 250) / ticks).toInt().coerceIn(30, 300)
            val c = VibrationEffect.startComposition()
                .addPrimitive(VibrationEffect.Composition.PRIMITIVE_SLOW_RISE, 0.25f)
            for (i in 1..ticks) {
                c.addPrimitive(
                    VibrationEffect.Composition.PRIMITIVE_TICK,
                    0.15f + 0.45f * i / ticks,
                    gap,
                )
            }
            v.vibrate(c.compose())
            return true
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && v.hasAmplitudeControl()) {
            val steps = 10
            val step = (ms / steps).coerceAtLeast(20)
            val timings = LongArray(steps) { step }
            val amplitudes = IntArray(steps) { i -> 12 + (90 * i / (steps - 1)) }
            v.vibrate(VibrationEffect.createWaveform(timings, amplitudes, -1))
            return true
        }
        return false
    }
}
