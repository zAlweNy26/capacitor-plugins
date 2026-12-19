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

    @Test
    fun peakIsTheLargestAbsoluteSample() {
        val samples = shortArrayOf(120, -16384, 900, 0)
        assertEquals(16384, SoundMath.peak(samples, samples.size))
    }

    @Test
    fun peakReadsOnlyTheFilledPartOfTheBuffer() {
        val samples = shortArrayOf(10, 20, 30000, 30000)
        assertEquals(20, SoundMath.peak(samples, 2))
    }

    @Test
    fun peakClampsTheMinimumSampleToTheMaxAmplitude() {
        val samples = shortArrayOf(Short.MIN_VALUE)
        assertEquals(32767, SoundMath.peak(samples, 1))
    }

    @Test
    fun intervalDefaultsTo250Milliseconds() {
        assertEquals(250L, SoundMath.intervalMs(null))
    }

    @Test
    fun intervalKeepsAValueInsideTheLimits() {
        assertEquals(100L, SoundMath.intervalMs(100))
    }

    @Test
    fun intervalIsClampedBetween50MillisecondsAnd5Seconds() {
        assertEquals(50L, SoundMath.intervalMs(10))
        assertEquals(50L, SoundMath.intervalMs(-1))
        assertEquals(5000L, SoundMath.intervalMs(60000))
    }

    @Test
    fun peakOfNoSamplesIsZero() {
        assertEquals(0, SoundMath.peak(shortArrayOf(), 0))
        assertEquals(0, SoundMath.peak(shortArrayOf(5), -1))
    }
}
