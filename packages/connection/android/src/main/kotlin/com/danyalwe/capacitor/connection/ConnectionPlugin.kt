package com.danyalwe.capacitor.connection

import android.Manifest
import com.getcapacitor.JSObject
import com.getcapacitor.Plugin
import com.getcapacitor.PluginCall
import com.getcapacitor.PluginMethod
import com.getcapacitor.annotation.CapacitorPlugin
import com.getcapacitor.annotation.Permission

@CapacitorPlugin(
    name = "Connection",
    permissions = [
        Permission(
            alias = "connection",
            strings = arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.READ_PHONE_STATE
            )
        )
    ]
)
class ConnectionPlugin : Plugin() {
    private lateinit var implementation: Connection

    override fun load() {
        super.load()
        implementation = Connection(this, context)
    }

    fun notify(eventName: String, data: JSObject, retainUntilConsumed: Boolean): Unit {
        return notifyListeners(eventName, data, retainUntilConsumed)
    }

    @PluginMethod
    fun getInfos(call: PluginCall) {
        call.resolve(implementation.getInfos())
    }

    @PluginMethod
    fun start(call: PluginCall) {
        implementation.start()
        call.resolve()
    }

    @PluginMethod
    fun stop(call: PluginCall) {
        implementation.stop()
        call.resolve()
    }

    override fun removeAllListeners(call: PluginCall) {
        implementation.stop()
        super.removeAllListeners(call)
    }
}
