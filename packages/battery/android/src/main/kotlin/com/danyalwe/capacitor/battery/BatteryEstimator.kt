package com.danyalwe.capacitor.battery

import kotlin.math.abs
import kotlin.math.roundToInt

data class BatteryReading(
    val timestamp: Long,
    val isCharging: Boolean,
    val amperageA: Double
)

object BatteryEstimator {
    const val MIN_CURRENT_AMPS = 0.005
    const val HISTORY_WINDOW_MS = 10 * 60 * 1000L

    private const val MIN_TOTAL_CAPACITY_MAH = 100.0
    private const val MAX_TOTAL_CAPACITY_MAH = 50_000.0
    private const val MAX_VALID_CURRENT_UA = 50_000_000
    private const val MAX_VALID_CHARGE_COUNTER_UA = 500_000_000

    fun isValidTotalCapacityMah(value: Double): Boolean =
        value.isFinite() && value in MIN_TOTAL_CAPACITY_MAH..MAX_TOTAL_CAPACITY_MAH

    fun sanitizeCurrentAmps(rawMicroAmps: Int): Double {
        if (rawMicroAmps == Int.MIN_VALUE || abs(rawMicroAmps) > MAX_VALID_CURRENT_UA)
            return 0.0
        return rawMicroAmps / 1_000_000.0
    }

    fun normalizeCurrentAmps(amperageA: Double, isCharging: Boolean): Double {
        if (amperageA == 0.0) return 0.0
        return if (isCharging) abs(amperageA) else -abs(amperageA)
    }

    fun currentCapacityMah(rawChargeCounterUah: Int): Double? {
        if (rawChargeCounterUah <= 0 || rawChargeCounterUah > MAX_VALID_CHARGE_COUNTER_UA)
            return null
        return rawChargeCounterUah / 1000.0
    }

    fun parseSysfsCapacityMah(rawUah: String): Double? {
        val uah = rawUah.trim().toLongOrNull() ?: return null
        if (uah <= 0) return null
        val capacityMah = uah / 1000.0
        return capacityMah.takeIf(::isValidTotalCapacityMah)
    }

    fun inferTotalCapacityMah(chargeCounterUah: Int, level: Int): Double? {
        val capacityMah = currentCapacityMah(chargeCounterUah) ?: return null
        if (level !in 1..100) return null
        val estimatedMah = capacityMah * 100.0 / level
        return estimatedMah.takeIf(::isValidTotalCapacityMah)
    }

    fun estimateChargingMinutes(
        history: List<BatteryReading>,
        totalCapacityMah: Double,
        currentCapacityMah: Double,
        now: Long
    ): Int? {
        if (!isValidTotalCapacityMah(totalCapacityMah)) return null
        val remainingMah = totalCapacityMah - currentCapacityMah
        if (remainingMah <= 0) return 0

        val averageCurrentA = averageAbsCurrentAmps(history, now, charging = true) ?: return null
        return capacityToMinutes(remainingMah, averageCurrentA)
    }

    fun estimateDischargingMinutes(
        history: List<BatteryReading>,
        currentCapacityMah: Double,
        now: Long
    ): Int? {
        if (currentCapacityMah <= 0) return 0

        val averageCurrentA = averageAbsCurrentAmps(history, now, charging = false) ?: return null
        return capacityToMinutes(currentCapacityMah, averageCurrentA)
    }

    private fun averageAbsCurrentAmps(
        history: List<BatteryReading>,
        now: Long,
        charging: Boolean
    ): Double? {
        val readings = history.filter {
            it.isCharging == charging &&
                it.timestamp >= now - HISTORY_WINDOW_MS &&
                abs(it.amperageA) >= MIN_CURRENT_AMPS
        }
        if (readings.size < 2) return null
        return readings.map { abs(it.amperageA) }.average()
    }

    private fun capacityToMinutes(capacityMah: Double, currentAmps: Double): Int =
        (capacityMah / (currentAmps * 1000.0) * 60.0).roundToInt().coerceAtLeast(1)
}
