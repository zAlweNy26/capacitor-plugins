package com.danyalwe.capacitor.sound

import kotlin.math.log10

internal object SoundMath {
    private const val REFERENCE_AMPLITUDE = 2700.0

    fun decibels(amplitude: Int): Double? {
        if (amplitude <= 0) return null
        val value = 20.0 * log10(amplitude / REFERENCE_AMPLITUDE)
        return if (value.isFinite()) value else null
    }
}
