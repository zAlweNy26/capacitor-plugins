package com.danyalwe.capacitor.sound

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SoundMathTest {
    @Test
    fun referenceAmplitudeIsZeroDecibels() {
        assertEquals(0.0, SoundMath.decibels(2700)!!, 1e-9)
    }

    @Test
    fun calculatesDecibelsFromAmplitude() {
        assertEquals(20.0 * Math.log10(16384.0 / 2700.0), SoundMath.decibels(16384)!!, 1e-9)
    }

    @Test
    fun returnsNullForSilence() {
        assertNull(SoundMath.decibels(0))
    }
}
