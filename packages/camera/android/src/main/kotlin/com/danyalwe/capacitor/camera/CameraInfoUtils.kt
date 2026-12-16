package com.danyalwe.capacitor.camera

import kotlin.math.roundToInt

internal data class CameraSize(val width: Int, val height: Int)

internal object CameraInfoUtils {
    fun sortUniqueSizes(sizes: List<CameraSize>): List<CameraSize> {
        return sizes
            .filter { it.width > 0 && it.height > 0 }
            .distinctBy { it.width to it.height }
            .sortedWith(
                compareByDescending<CameraSize> { it.width.toLong() * it.height.toLong() }
                    .thenByDescending { it.width }
                    .thenByDescending { it.height }
            )
    }

    fun maxFrameRate(minFrameDurationNanos: Long?): Double? {
        if (minFrameDurationNanos == null || minFrameDurationNanos <= 0L) return null

        val fps = 1_000_000_000.0 / minFrameDurationNanos.toDouble()
        return (fps * 10).roundToInt() / 10.0
    }
}
