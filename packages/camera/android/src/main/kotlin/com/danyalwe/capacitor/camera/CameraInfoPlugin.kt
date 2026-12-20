package com.danyalwe.capacitor.camera

import com.getcapacitor.Plugin
import com.getcapacitor.PluginCall
import com.getcapacitor.PluginMethod
import com.getcapacitor.annotation.CapacitorPlugin

@CapacitorPlugin(name = "CameraInfo")
class CameraInfoPlugin : Plugin() {
    private var implementation: CameraInfo? = null
    private var torch: Torch? = null

    override fun load() {
        super.load()
        implementation = CameraInfo(context)
        torch = Torch.from(context)
    }

    @PluginMethod
    fun getInfos(call: PluginCall) {
        call.resolve(implementation?.getInfos())
    }

    @PluginMethod
    fun setTorch(call: PluginCall) {
        val id = call.getString("id")
        val enabled = call.getBoolean("enabled")
        if (id == null || enabled == null) {
            call.reject("Both id and enabled are required.")
            return
        }

        try {
            torch?.set(id, enabled) ?: throw TorchUnavailableException(id)
            call.resolve()
        } catch (error: TorchUnavailableException) {
            call.reject(error.message, "unavailable", error)
        } catch (error: IllegalArgumentException) {
            // Thrown for an unknown camera id.
            call.reject(error.message, "unavailable", error)
        } catch (error: Exception) {
            // CameraAccessException: the camera is in use or disabled by policy.
            call.reject(error.message, "failed", error)
        }
    }
}
