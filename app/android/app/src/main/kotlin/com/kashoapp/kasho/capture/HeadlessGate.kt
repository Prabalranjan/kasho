package com.kashoapp.kasho.capture

/**
 * One headless Flutter engine at a time (WP 1e-03): background capture
 * (ADR-0013 section 5) and daily reminders both open the encrypted database
 * from a headless engine, so they take turns instead of running two at once.
 * Main thread only. Whoever [enter]s must [leave] exactly once.
 */
object HeadlessGate {
    private var busy = false
    private val waiting = ArrayDeque<() -> Unit>()

    /** Runs [start] now when no headless run is going, else after it ends. */
    fun enter(start: () -> Unit) {
        if (busy) {
            waiting.addLast(start)
            return
        }
        busy = true
        start()
    }

    /** The current run ended: the next waiting one starts. */
    fun leave() {
        val next = waiting.removeFirstOrNull()
        if (next == null) {
            busy = false
        } else {
            next()
        }
    }
}
