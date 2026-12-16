package com.danyalwe.capacitor.camera

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class CameraInfoUtilsTest {
    @Test
    fun sortsAndDeduplicatesSizes() {
        val sizes = listOf(
            CameraSize(1920, 1080),
            CameraSize(4032, 3024),
            CameraSize(4032, 3024),
            CameraSize(0, 1080),
            CameraSize(3840, 2160)
        )

        val sorted = CameraInfoUtils.sortUniqueSizes(sizes)

        assertEquals(
            listOf(
                CameraSize(4032, 3024),
                CameraSize(3840, 2160),
                CameraSize(1920, 1080)
            ),
            sorted
        )
    }

    @Test
    fun calculatesFrameRateFromDuration() {
        assertEquals(30.0, CameraInfoUtils.maxFrameRate(33_333_333L) ?: 0.0, 0.1)
        assertEquals(60.0, CameraInfoUtils.maxFrameRate(16_666_667L) ?: 0.0, 0.1)
        assertNull(CameraInfoUtils.maxFrameRate(null))
        assertNull(CameraInfoUtils.maxFrameRate(0L))
    }
}
