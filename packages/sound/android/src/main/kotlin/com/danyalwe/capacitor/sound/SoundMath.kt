package com.danyalwe.capacitor.sound

import kotlin.math.abs
import kotlin.math.log10

internal object SoundMath {
    const val MAX_AMPLITUDE = 32767
    private const val REFERENCE_AMPLITUDE = 2700.0
    private const val DEFAULT_INTERVAL_MS = 250L
    private const val MIN_INTERVAL_MS = 50L
    private const val MAX_INTERVAL_MS = 5000L

    /** Milliseconds between readings: the requested value kept between 50 ms and 5 s, else 250 ms. */
    fun intervalMs(requested: Int?): Long =
        requested?.toLong()?.coerceIn(MIN_INTERVAL_MS, MAX_INTERVAL_MS) ?: DEFAULT_INTERVAL_MS

    fun decibels(amplitude: Int): Double? {
        if (amplitude <= 0) return null
        val value = 20.0 * log10(amplitude / REFERENCE_AMPLITUDE)
        return if (value.isFinite()) value else null
    }

    /** Largest absolute value among the first [count] 16-bit samples, on the 0–32767 scale. */
    fun peak(samples: ShortArray, count: Int): Int {
        var peak = 0
        for (i in 0 until minOf(count, samples.size)) {
            val value = abs(samples[i].toInt())
            if (value > peak) peak = value
        }
        return minOf(peak, MAX_AMPLITUDE)
    }
}
