package com.danyalwe.capacitor.camera

import android.content.Context
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager

class TorchUnavailableException(id: String) : Exception("Camera $id has no torch.")

/** Switches a camera torch; the camera calls are injected so the checks run in unit tests. */
class Torch(
    private val hasFlash: (String) -> Boolean,
    private val setMode: (String, Boolean) -> Unit
) {
    fun set(id: String, enabled: Boolean) {
        if (!hasFlash(id)) throw TorchUnavailableException(id)
        setMode(id, enabled)
    }

    companion object {
        fun from(context: Context): Torch {
            val manager = context.getSystemService(Context.CAMERA_SERVICE) as? CameraManager
            return Torch(
                hasFlash = { id ->
                    manager?.getCameraCharacteristics(id)?.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
                },
                setMode = { id, enabled ->
                    manager?.setTorchMode(id, enabled) ?: throw TorchUnavailableException(id)
                }
            )
        }
    }
}
