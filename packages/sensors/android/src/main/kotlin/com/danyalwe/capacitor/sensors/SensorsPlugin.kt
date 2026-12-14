package com.danyalwe.capacitor.sensors

import android.util.Log
import android.Manifest
import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorManager
import com.getcapacitor.JSArray
import com.getcapacitor.JSObject
import com.getcapacitor.PermissionState
import com.getcapacitor.Plugin
import com.getcapacitor.PluginCall
import com.getcapacitor.PluginMethod
import com.getcapacitor.annotation.CapacitorPlugin
import com.getcapacitor.annotation.Permission
import com.getcapacitor.annotation.PermissionCallback

private const val BODY_SENSORS_ALIAS = "bodySensors"
private const val ACTIVITY_RECOGNITION_ALIAS = "activityRecognition"

@CapacitorPlugin(
    name = "Sensors",
    permissions = [
        Permission(
            alias = BODY_SENSORS_ALIAS,
            strings = [Manifest.permission.BODY_SENSORS]
        ),
        Permission(
            alias = ACTIVITY_RECOGNITION_ALIAS,
            strings = [Manifest.permission.ACTIVITY_RECOGNITION]
        )
    ]
)
class SensorsPlugin : Plugin() {
    private var sensors: ArrayList<PluginSensor> = arrayListOf()

    companion object {
        var sensorsManager: SensorManager? = null
    }

    override fun load() {
        super.load()
        sensorsManager = this.context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    }

    @PluginMethod
    override fun checkPermissions(call: PluginCall) {
        val typeStr = call.getString("type")
        val type = getSensorType(typeStr)

        if (typeStr != null && type == null) {
            call.reject("Invalid sensor type")
            return
        }

        val state = when {
            type == null -> getAggregatedPermissionState()
            requiredPermissionAlias(type) == null -> PermissionState.GRANTED
            else -> getPermissionState(requiredPermissionAlias(type)!!) ?: PermissionState.PROMPT
        }

        call.resolve(permissionStatus(state))
    }

    @PluginMethod
    override fun requestPermissions(call: PluginCall) {
        val typeStr = call.getString("type")
        val type = getSensorType(typeStr)

        if (typeStr != null && type == null) {
            call.reject("Invalid sensor type")
            return
        }

        if (type != null) {
            val alias = requiredPermissionAlias(type)

            if (alias == null) {
                call.resolve(permissionStatus(PermissionState.GRANTED))
                return
            }

            if (getPermissionState(alias) == PermissionState.GRANTED) {
                call.resolve(permissionStatus(PermissionState.GRANTED))
                return
            }

            requestPermissionForAlias(alias, call, "sensorPermissionCallback")
            return
        }

        if (getAggregatedPermissionState() == PermissionState.GRANTED) {
            call.resolve(permissionStatus(PermissionState.GRANTED))
            return
        }

        requestPermissionForAliases(
            arrayOf(BODY_SENSORS_ALIAS, ACTIVITY_RECOGNITION_ALIAS),
            call,
            "sensorPermissionCallback"
        )
    }

    @PermissionCallback
    private fun sensorPermissionCallback(call: PluginCall) {
        val type = getSensorType(call.getString("type"))
        val alias = type?.let { requiredPermissionAlias(it) }

        val state = when {
            type == null -> getAggregatedPermissionState()
            alias == null -> PermissionState.GRANTED
            else -> getPermissionState(alias) ?: PermissionState.DENIED
        }

        call.resolve(permissionStatus(state))
    }

    private fun requiredPermissionAlias(type: SensorType): String? = when (type) {
        SensorType.HEART_BEAT, SensorType.HEART_RATE -> BODY_SENSORS_ALIAS
        SensorType.STEP_COUNTER, SensorType.STEP_DETECTOR -> ACTIVITY_RECOGNITION_ALIAS
        else -> null
    }

    private fun getAggregatedPermissionState(): PermissionState {
        val states = listOf(
            getPermissionState(BODY_SENSORS_ALIAS) ?: PermissionState.PROMPT,
            getPermissionState(ACTIVITY_RECOGNITION_ALIAS) ?: PermissionState.PROMPT
        )

        if (states.all { it == PermissionState.GRANTED }) return PermissionState.GRANTED
        if (states.any { it == PermissionState.DENIED }) return PermissionState.DENIED
        if (states.any { it == PermissionState.PROMPT_WITH_RATIONALE }) return PermissionState.PROMPT_WITH_RATIONALE
        return PermissionState.PROMPT
    }

    private fun permissionStatus(state: PermissionState): JSObject {
        val ret = JSObject()
        ret.put("sensors", state.toString())
        return ret
    }

    @PluginMethod
    fun init(call: PluginCall) {
        val type = this.getSensorType(call.getString("type"))
        val delay = call.getInt("delay", 3)?.toEnum<SensorDelay>()!!

        if (type == null) {
            call.reject("Invalid sensor type")
            return
        }

        if (!isPresent(type)) {
            call.resolve()
            return
        }

        var newSensor = this.sensors.find { it.type == type }

        if (newSensor == null) {
            newSensor = if (type == SensorType.ABSOLUTE_ORIENTATION || type == SensorType.RELATIVE_ORIENTATION) {
                Orientation(this, type, delay)
            } else {
                SensorInstance(this, type, delay)
            }
            this.sensors.add(newSensor)
        }

        call.resolve(newSensor.init())
    }

    fun notify(eventName: String, data: JSObject, retainUntilConsumed: Boolean): Unit {
        return notifyListeners(eventName, data, retainUntilConsumed)
    }

    private fun getSensorType(typeStr: String?): SensorType? {
        return typeStr?.let {
            try {
                SensorType.valueOf(it)
            } catch (e: IllegalArgumentException) {
                null
            }
        }
    }

    private fun isPresent(sensor: SensorType): Boolean {
        if (sensor == SensorType.RELATIVE_ORIENTATION) {
            val accelerometerAvailable = sensorsManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) != null
            val magnetometerAvailable = sensorsManager?.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD) != null
            return accelerometerAvailable && magnetometerAvailable
        }
        if (sensor == SensorType.ABSOLUTE_ORIENTATION) {
            val gravitySensorAvailable = sensorsManager?.getDefaultSensor(Sensor.TYPE_GRAVITY) != null
            val magnetometerAvailable = sensorsManager?.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD) != null
            return gravitySensorAvailable && magnetometerAvailable
        }
        return sensorsManager?.getDefaultSensor(sensor.type) != null
    }

    @PluginMethod
    fun getAvailableSensors(call: PluginCall) {
        val sensorsList = sensorsManager?.getSensorList(Sensor.TYPE_ALL)?.mapNotNull { SensorType.fromInt(it.type)?.name }?.distinct()?.toMutableList() ?: mutableListOf()
        if (sensorsList.contains(SensorType.MAGNETOMETER.name) && sensorsList.contains(SensorType.ACCELEROMETER.name)) sensorsList.add(SensorType.RELATIVE_ORIENTATION.name)
        if (sensorsList.contains(SensorType.MAGNETOMETER.name) && sensorsList.contains(SensorType.GRAVITY.name)) sensorsList.add(SensorType.ABSOLUTE_ORIENTATION.name)
        val list = JSArray(sensorsList)
        val ret = JSObject()
        ret.put("sensors", list)
        call.resolve(ret)
    }

    @PluginMethod
    fun start(call: PluginCall) {
        val type = this.getSensorType(call.getString("type"))
        
        if (type == null) {
            call.reject("Invalid sensor type")
            return
        }
        
        val sensorInstance = this.sensors.find { it.type == type }
        
        if (sensorInstance == null) {
            call.reject("Sensor not initialized. Call init() first.")
            return
        }
        
        Log.d("Start", "Sensors Plugin")
        sensorInstance.start()
        call.resolve()
    }

    @PluginMethod
    fun stop(call: PluginCall) {
        val type = this.getSensorType(call.getString("type"))
        
        if (type == null) {
            call.reject("Invalid sensor type")
            return
        }
        
        val sensorInstance = this.sensors.find { it.type == type }
        
        if (sensorInstance == null) {
            call.reject("Sensor not found or not initialized")
            return
        }
        
        sensorInstance.stop()
        call.resolve()
        Log.d("Stop", "Sensors Plugin")
    }
}