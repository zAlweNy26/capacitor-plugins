package com.danyalwe.capacitor.battery

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import com.getcapacitor.JSObject
import java.io.File
import java.util.Timer
import java.util.TimerTask

class Battery(
    private val plugin: BatteryPlugin,
    private val context: Context
) {
    private val intentFilter = IntentFilter()
    private var timer: Timer? = null
    private var cachedTotalCapacityMah: Double? = null
    private val maxHistorySize = 10
    private var batteryLevelHistory = mutableListOf<BatteryReading>()

    init {
        intentFilter.addAction(Intent.ACTION_BATTERY_CHANGED)
        intentFilter.addAction(Intent.ACTION_POWER_CONNECTED)
        intentFilter.addAction(Intent.ACTION_POWER_DISCONNECTED)
        intentFilter.addAction(Intent.ACTION_BATTERY_LOW)
        intentFilter.addAction(Intent.ACTION_BATTERY_OKAY)
    }

    fun getInfos(): JSObject {
        val content = JSObject()

        val batteryIntent = context.registerReceiver(null, intentFilter)
        val batteryManager = context.getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
        val rawChargeCounterUah = batteryManager?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER) ?: 0
        val level = batteryManager?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: 0
        val totalCapacity = resolveTotalCapacity(context, rawChargeCounterUah, level)
        val technology = batteryIntent?.getStringExtra(BatteryManager.EXTRA_TECHNOLOGY)
        val hasBattery = batteryIntent?.getBooleanExtra(BatteryManager.EXTRA_PRESENT, false)

        content.put("totalCapacity", totalCapacity)
        content.put("technology", technology ?: "Unknown")
        content.put("hasBattery", hasBattery)

        return content
    }

    fun start() {
        timer?.cancel()
        timer?.purge()
        timer = Timer("CheckUsage")
        timer?.schedule(object : TimerTask() {
            override fun run() {
                plugin.activity.runOnUiThread {
                    val batteryIntent = context.registerReceiver(null, intentFilter)
                    if (batteryIntent != null) {
                        getValues(context, batteryIntent)
                    }
                }
            }
        }, 100, 1000) // Start after 100ms, repeat every second
    }

    fun stop() {
        batteryLevelHistory.clear()
        timer?.cancel()
        timer?.purge()
    }

    fun getValues(context: Context, intent: Intent): JSObject {
        val content = JSObject()

        val batteryManager = context.getSystemService(Context.BATTERY_SERVICE) as BatteryManager

        val rawChargeCounterUah = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER)
        val level = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        val totalCapacity = resolveTotalCapacity(context, rawChargeCounterUah, level) // mAh
        val currentCapacity = BatteryEstimator.currentCapacityMah(rawChargeCounterUah)
            ?: if (totalCapacity > 0 && level > 0) totalCapacity * level / 100.0 else 0.0 // mAh
        val temperature = intent.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0).toFloat() / 10 // °C
        val voltage = intent.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0) / 1000.0 // V
        val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, 1)
        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING
        val amperage = BatteryEstimator.normalizeCurrentAmps(
            BatteryEstimator.sanitizeCurrentAmps(
                batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW)
            ),
            isCharging
        ) // A
        val wattage = voltage * amperage // W
        val chargeMode = intent.getIntExtra(BatteryManager.EXTRA_PLUGGED, -1)
        val health = intent.getIntExtra(BatteryManager.EXTRA_HEALTH, 1)
        val realPercentage = if (totalCapacity > 0) currentCapacity * 100.0 / totalCapacity else 0.0

        val currentTime = System.currentTimeMillis()
        updateBatteryHistory(amperage, currentTime, isCharging)

        val chargingTime = if (isCharging) {
            BatteryEstimator.estimateChargingMinutes(
                batteryLevelHistory,
                totalCapacity,
                currentCapacity,
                currentTime
            ) ?: 0
        } else {
            0
        }
        val dischargingTime = if (!isCharging && status != BatteryManager.BATTERY_STATUS_FULL) {
            BatteryEstimator.estimateDischargingMinutes(
                batteryLevelHistory,
                currentCapacity,
                currentTime
            ) ?: 0
        } else {
            0
        }

        content.put("level", level)
        content.put("currentCapacity", currentCapacity)
        content.put("realPercentage", realPercentage)
        content.put("isCharging", isCharging)
        content.put("temperature", temperature)
        content.put("voltage", voltage)
        content.put("amperage", amperage)
        content.put("wattage", wattage)
        content.put("health", BatteryHealth.fromInt(health)?.name ?: BatteryHealth.UNKNOWN)
        content.put("status", BatteryStatus.fromInt(status)?.name ?: BatteryStatus.UNKNOWN)
        content.put("chargeMode", BatteryChargeMode.fromInt(chargeMode)?.name ?: BatteryChargeMode.UNKNOWN)
        content.put("chargingTime", chargingTime)
        content.put("dischargingTime", dischargingTime)
        content.put("remainingTime", dischargingTime)

        this.plugin.notify("batteryChange", content, true)

        return content
    }

    private fun resolveTotalCapacity(context: Context, rawChargeCounterUah: Int, level: Int): Double {
        cachedTotalCapacityMah?.let { return it }

        readSysfsCapacityMah()?.let {
            cachedTotalCapacityMah = it
            return it
        }

        readPowerProfileCapacityMah(context)?.let {
            cachedTotalCapacityMah = it
            return it
        }

        return BatteryEstimator.inferTotalCapacityMah(rawChargeCounterUah, level) ?: 0.0
    }

    private fun readSysfsCapacityMah(): Double? {
        val paths = listOf(
            "/sys/class/power_supply/battery/charge_full_design",
            "/sys/class/power_supply/battery/charge_full"
        )
        for (path in paths) {
            val capacity = runCatching { File(path).readText() }.getOrNull()
                ?.let(BatteryEstimator::parseSysfsCapacityMah)
            if (capacity != null) return capacity
        }
        return null
    }

    @SuppressLint("PrivateApi")
    private fun readPowerProfileCapacityMah(context: Context): Double? {
        return try {
            val powerProfileClass = Class.forName("com.android.internal.os.PowerProfile")
            val powerProfile = powerProfileClass
                .getConstructor(Context::class.java)
                .newInstance(context)
            val capacity = powerProfileClass
                .getMethod("getBatteryCapacity")
                .invoke(powerProfile) as? Double
                ?: return null
            capacity.takeIf(BatteryEstimator::isValidTotalCapacityMah)
        } catch (e: Exception) {
            null
        }
    }

    private fun updateBatteryHistory(amperageA: Double, timestamp: Long, isCharging: Boolean) {
        batteryLevelHistory.add(BatteryReading(timestamp, isCharging, amperageA))
        if (batteryLevelHistory.size > maxHistorySize) {
            batteryLevelHistory.removeAt(0)
        }
        val cutoff = timestamp - BatteryEstimator.HISTORY_WINDOW_MS
        batteryLevelHistory.removeAll { it.timestamp < cutoff }
    }
}
