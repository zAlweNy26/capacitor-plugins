package com.danyalwe.capacitor.sound

import android.Manifest
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.Looper
import com.getcapacitor.JSObject
import com.getcapacitor.PermissionState
import com.getcapacitor.Plugin
import com.getcapacitor.PluginCall
import com.getcapacitor.PluginMethod
import com.getcapacitor.annotation.CapacitorPlugin
import com.getcapacitor.annotation.Permission
import com.getcapacitor.annotation.PermissionCallback
import java.io.File

private const val MICROPHONE_ALIAS = "microphone"
private const val SAMPLE_INTERVAL_MS = 250L

@CapacitorPlugin(
    name = "Sound",
    permissions = [
        Permission(
            alias = MICROPHONE_ALIAS,
            strings = [Manifest.permission.RECORD_AUDIO]
        )
    ]
)
class SoundPlugin : Plugin() {
    private var recorder: MediaRecorder? = null
    private var handler: Handler? = null
    private var outputFile: File? = null

    private val tick = object : Runnable {
        override fun run() {
            val current = recorder
            if (current == null) {
                handler = null
                return
            }

            val amplitude = try {
                current.maxAmplitude
            } catch (error: IllegalStateException) {
                0
            }

            val decibels = SoundMath.decibels(amplitude)
            if (decibels != null) {
                val data = JSObject()
                data.put("amplitude", amplitude)
                data.put("decibels", decibels)
                data.put("timestamp", System.currentTimeMillis())
                notifyListeners("soundLevel", data, true)
            }

            handler?.postDelayed(this, SAMPLE_INTERVAL_MS)
        }
    }

    @PluginMethod
    override fun checkPermissions(call: PluginCall) {
        val state = getPermissionState(MICROPHONE_ALIAS) ?: PermissionState.PROMPT
        call.resolve(permissionStatus(state))
    }

    @PluginMethod
    override fun requestPermissions(call: PluginCall) {
        if (getPermissionState(MICROPHONE_ALIAS) == PermissionState.GRANTED) {
            call.resolve(permissionStatus(PermissionState.GRANTED))
            return
        }

        requestPermissionForAlias(MICROPHONE_ALIAS, call, "soundPermissionCallback")
    }

    @PermissionCallback
    private fun soundPermissionCallback(call: PluginCall) {
        val state = getPermissionState(MICROPHONE_ALIAS) ?: PermissionState.DENIED
        call.resolve(permissionStatus(state))
    }

    @PluginMethod
    fun start(call: PluginCall) {
        if (recorder != null) {
            call.resolve()
            return
        }

        if (getPermissionState(MICROPHONE_ALIAS) != PermissionState.GRANTED) {
            call.reject("Microphone permission not granted.")
            return
        }

        val file = File(context.cacheDir, "sound-meter.3gp")
        var newRecorder: MediaRecorder? = null

        try {
            newRecorder = createRecorder()
            newRecorder.setAudioSource(MediaRecorder.AudioSource.MIC)
            newRecorder.setOutputFormat(MediaRecorder.OutputFormat.THREE_GPP)
            newRecorder.setAudioEncoder(MediaRecorder.AudioEncoder.AMR_NB)
            newRecorder.setOutputFile(file.absolutePath)
            newRecorder.prepare()
            newRecorder.start()
        } catch (error: Exception) {
            try {
                newRecorder?.release()
            } catch (_: Exception) {
            }
            file.delete()
            call.reject("Unable to start the sound meter: ${error.message}", error)
            return
        }

        recorder = newRecorder
        outputFile = file
        handler = Handler(Looper.getMainLooper()).also {
            it.postDelayed(tick, SAMPLE_INTERVAL_MS)
        }
        call.resolve()
    }

    @PluginMethod
    fun stop(call: PluginCall) {
        stopMeter()
        call.resolve()
    }

    override fun handleOnDestroy() {
        stopMeter()
        super.handleOnDestroy()
    }

    @Suppress("DEPRECATION")
    private fun createRecorder(): MediaRecorder {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(context)
        } else {
            MediaRecorder()
        }
    }

    private fun stopMeter() {
        handler?.removeCallbacksAndMessages(null)
        handler = null

        val current = recorder
        recorder = null
        if (current != null) {
            try {
                current.stop()
            } catch (_: Exception) {
            }
            try {
                current.release()
            } catch (_: Exception) {
            }
        }

        outputFile?.delete()
        outputFile = null
    }

    private fun permissionStatus(state: PermissionState): JSObject {
        val ret = JSObject()
        ret.put("microphone", state.toString())
        return ret
    }
}
