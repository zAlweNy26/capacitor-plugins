package com.danyalwe.capacitor.camera

import com.getcapacitor.Plugin
import com.getcapacitor.PluginCall
import com.getcapacitor.PluginMethod
import com.getcapacitor.annotation.CapacitorPlugin

@CapacitorPlugin(name = "CameraInfo")
class CameraInfoPlugin : Plugin() {
    private var implementation: CameraInfo? = null

    override fun load() {
        super.load()
        implementation = CameraInfo(context)
    }

    @PluginMethod
    fun getInfos(call: PluginCall) {
        call.resolve(implementation?.getInfos())
    }
}
