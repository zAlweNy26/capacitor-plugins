package com.danyalwe.capacitor.battery

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class BatteryEstimatorTest {
    private fun reading(
        timestamp: Long,
        isCharging: Boolean,
        amperageA: Double
    ) = BatteryReading(timestamp, isCharging, amperageA)

    @Test
    fun chargingTimeUsesPositiveCurrent() {
        val history = listOf(
            reading(0, true, 3.0),
            reading(1000, true, 3.0)
        )

        assertEquals(60, BatteryEstimator.estimateChargingMinutes(history, 4500.0, 1500.0, 1000))
    }

    @Test
    fun chargingTimeDoesNotDependOnCurrentSign() {
        val history = listOf(
            reading(0, true, -3.0),
            reading(1000, true, 3.0)
        )

        assertEquals(60, BatteryEstimator.estimateChargingMinutes(history, 4500.0, 1500.0, 1000))
    }

    @Test
    fun chargingTimeAveragesRecentChargingReadings() {
        val history = listOf(
            reading(0, true, 2.0),
            reading(1000, true, 4.0)
        )

        assertEquals(60, BatteryEstimator.estimateChargingMinutes(history, 4500.0, 1500.0, 1000))
    }

    @Test
    fun chargingTimeRequiresTwoChargingReadings() {
        assertEquals(
            null,
            BatteryEstimator.estimateChargingMinutes(listOf(reading(1000, true, 3.0)), 4500.0, 1500.0, 1000)
        )
        assertEquals(
            null,
            BatteryEstimator.estimateChargingMinutes(
                listOf(reading(0, false, 3.0), reading(1000, false, 3.0)),
                4500.0,
                1500.0,
                1000
            )
        )
    }

    @Test
    fun chargingTimeIgnoresLowCurrentReadings() {
        val history = listOf(
            reading(0, true, 3.0),
            reading(1000, true, 0.004)
        )

        assertNull(BatteryEstimator.estimateChargingMinutes(history, 4500.0, 1500.0, 1000))
    }

    @Test
    fun chargingTimeIgnoresStaleReadings() {
        val history = listOf(
            reading(0, true, 3.0),
            reading(1000, true, 3.0)
        )
        val now = BatteryEstimator.HISTORY_WINDOW_MS + 1001

        assertNull(BatteryEstimator.estimateChargingMinutes(history, 4500.0, 1500.0, now))
    }

    @Test
    fun chargingTimeIsZeroWhenFullOrOverCapacity() {
        val history = listOf(
            reading(0, true, 3.0),
            reading(1000, true, 3.0)
        )

        assertEquals(0, BatteryEstimator.estimateChargingMinutes(history, 4500.0, 4500.0, 1000))
        assertEquals(0, BatteryEstimator.estimateChargingMinutes(history, 4500.0, 4600.0, 1000))
    }

    @Test
    fun chargingTimeRequiresValidTotalCapacity() {
        val history = listOf(
            reading(0, true, 3.0),
            reading(1000, true, 3.0)
        )

        assertNull(BatteryEstimator.estimateChargingMinutes(history, 0.0, 1500.0, 1000))
        assertNull(BatteryEstimator.estimateChargingMinutes(history, 50.0, 25.0, 1000))
        assertNull(BatteryEstimator.estimateChargingMinutes(history, Double.NaN, 1500.0, 1000))
    }

    @Test
    fun chargingTimeRoundsPositiveEstimatesUpToOneMinute() {
        val history = listOf(
            reading(0, true, 3.0),
            reading(1000, true, 3.0)
        )

        assertEquals(1, BatteryEstimator.estimateChargingMinutes(history, 4500.0, 4499.9, 1000))
    }

    @Test
    fun dischargingTimeUsesAbsoluteCurrent() {
        val negativeHistory = listOf(
            reading(0, false, -1.5),
            reading(1000, false, -1.5)
        )
        val positiveHistory = listOf(
            reading(0, false, 1.5),
            reading(1000, false, 1.5)
        )

        assertEquals(120, BatteryEstimator.estimateDischargingMinutes(negativeHistory, 3000.0, 1000))
        assertEquals(120, BatteryEstimator.estimateDischargingMinutes(positiveHistory, 3000.0, 1000))
    }

    @Test
    fun dischargingTimeRequiresTwoNonChargingReadings() {
        assertEquals(
            null,
            BatteryEstimator.estimateDischargingMinutes(listOf(reading(1000, false, -1.5)), 3000.0, 1000)
        )
        assertEquals(
            null,
            BatteryEstimator.estimateDischargingMinutes(
                listOf(reading(0, true, -1.5), reading(1000, true, -1.5)),
                3000.0,
                1000
            )
        )
    }

    @Test
    fun dischargingTimeIsZeroWithoutStoredCapacity() {
        assertEquals(0, BatteryEstimator.estimateDischargingMinutes(emptyList(), 0.0, 1000))
    }

    @Test
    fun sanitizesRawCurrentReadings() {
        assertEquals(1.5, BatteryEstimator.sanitizeCurrentAmps(1_500_000), 0.0)
        assertEquals(-2.0, BatteryEstimator.sanitizeCurrentAmps(-2_000_000), 0.0)
        assertEquals(0.0, BatteryEstimator.sanitizeCurrentAmps(0), 0.0)
        assertEquals(0.0, BatteryEstimator.sanitizeCurrentAmps(Int.MIN_VALUE), 0.0)
        assertEquals(0.0, BatteryEstimator.sanitizeCurrentAmps(50_000_001), 0.0)
        assertEquals(50.0, BatteryEstimator.sanitizeCurrentAmps(50_000_000), 0.0)
    }

    @Test
    fun normalizesCurrentSignUsingChargingState() {
        assertEquals(1.5, BatteryEstimator.normalizeCurrentAmps(-1.5, true), 0.0)
        assertEquals(1.5, BatteryEstimator.normalizeCurrentAmps(1.5, true), 0.0)
        assertEquals(-1.5, BatteryEstimator.normalizeCurrentAmps(1.5, false), 0.0)
        assertEquals(-1.5, BatteryEstimator.normalizeCurrentAmps(-1.5, false), 0.0)
        assertEquals(0.0, BatteryEstimator.normalizeCurrentAmps(0.0, true), 0.0)
        assertEquals(0.0, BatteryEstimator.normalizeCurrentAmps(0.0, false), 0.0)
    }

    @Test
    fun parsesChargeCounter() {
        assertEquals(4500.0, BatteryEstimator.currentCapacityMah(4_500_000))
        assertNull(BatteryEstimator.currentCapacityMah(0))
        assertNull(BatteryEstimator.currentCapacityMah(-1))
        assertNull(BatteryEstimator.currentCapacityMah(500_000_001))
    }

    @Test
    fun parsesSysfsCapacity() {
        assertEquals(4500.0, BatteryEstimator.parseSysfsCapacityMah("4500000\n"))
        assertEquals(4200.0, BatteryEstimator.parseSysfsCapacityMah(" 4200000 "))
        assertNull(BatteryEstimator.parseSysfsCapacityMah(""))
        assertNull(BatteryEstimator.parseSysfsCapacityMah("abc"))
        assertNull(BatteryEstimator.parseSysfsCapacityMah("0"))
        assertNull(BatteryEstimator.parseSysfsCapacityMah("-5000000"))
        assertNull(BatteryEstimator.parseSysfsCapacityMah("10000"))
        assertNull(BatteryEstimator.parseSysfsCapacityMah("60000000"))
    }

    @Test
    fun infersTotalCapacityFromChargeCounterAndLevel() {
        assertEquals(4500.0, BatteryEstimator.inferTotalCapacityMah(1_800_000, 40))
        assertNull(BatteryEstimator.inferTotalCapacityMah(1_800_000, 0))
        assertNull(BatteryEstimator.inferTotalCapacityMah(1_800_000, 101))
        assertNull(BatteryEstimator.inferTotalCapacityMah(0, 40))
        assertNull(BatteryEstimator.inferTotalCapacityMah(100_000_000, 1))
    }
}
