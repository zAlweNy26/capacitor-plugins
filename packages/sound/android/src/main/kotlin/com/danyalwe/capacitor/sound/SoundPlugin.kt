package com.danyalwe.capacitor.sound

import android.Manifest
import android.annotation.SuppressLint
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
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
import java.util.concurrent.atomic.AtomicInteger

private const val MICROPHONE_ALIAS = "microphone"
private const val SAMPLE_RATE = 44100
private const val CHANNEL = AudioFormat.CHANNEL_IN_MONO
private const val ENCODING = AudioFormat.ENCODING_PCM_16BIT
private const val READER_JOIN_MS = 500L

// About 23 ms of audio per read, so even a 50 ms tick sees fresh samples.
private const val READ_CHUNK_FRAMES = 1024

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
    private var recorder: AudioRecord? = null
    private var reader: Thread? = null
    private var handler: Handler? = null
    private var intervalMs = SoundMath.intervalMs(null)

    // Highest sample since the last tick, like MediaRecorder.getMaxAmplitude().
    private val peak = AtomicInteger(0)

    private val tick = object : Runnable {
        override fun run() {
            if (recorder == null) {
                handler = null
                return
            }

            val amplitude = peak.getAndSet(0)
            val decibels = SoundMath.decibels(amplitude)
            if (decibels != null) {
                val data = JSObject()
                data.put("amplitude", amplitude)
                data.put("decibels", decibels)
                data.put("timestamp", System.currentTimeMillis())
                notifyListeners("soundLevel", data, true)
            }

            handler?.postDelayed(this, intervalMs)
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

        intervalMs = SoundMath.intervalMs(call.getInt("interval"))
        val newRecorder = try {
            createRecorder()
        } catch (error: Exception) {
            call.reject("Unable to start the sound meter: ${error.message}", error)
            return
        }

        recorder = newRecorder
        peak.set(0)
        reader = Thread({ readSamples(newRecorder) }, "SoundMeter").also { it.start() }
        handler = Handler(Looper.getMainLooper()).also {
            it.postDelayed(tick, intervalMs)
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

    // The permission is checked in start() through Capacitor's permission state.
    @SuppressLint("MissingPermission")
    private fun createRecorder(): AudioRecord {
        val minBuffer = AudioRecord.getMinBufferSize(SAMPLE_RATE, CHANNEL, ENCODING)
        if (minBuffer <= 0) {
            throw IllegalStateException("The microphone does not support 16-bit mono audio at $SAMPLE_RATE Hz.")
        }

        // At least one tick of audio, so a slow reader never drops samples between ticks.
        val bytesPerTick = (SAMPLE_RATE * intervalMs / 1000).toInt() * 2
        val newRecorder = AudioRecord(
            MediaRecorder.AudioSource.MIC,
            SAMPLE_RATE,
            CHANNEL,
            ENCODING,
            maxOf(minBuffer, bytesPerTick)
        )

        try {
            if (newRecorder.state != AudioRecord.STATE_INITIALIZED) {
                throw IllegalStateException("The microphone could not be opened.")
            }
            newRecorder.startRecording()
            if (newRecorder.recordingState != AudioRecord.RECORDSTATE_RECORDING) {
                throw IllegalStateException("The microphone is in use by another app.")
            }
        } catch (error: Exception) {
            newRecorder.release()
            throw error
        }

        return newRecorder
    }

    // Runs on its own thread: reads PCM into memory and keeps only the peak. Nothing is written to disk.
    private fun readSamples(source: AudioRecord) {
        val buffer = ShortArray(READ_CHUNK_FRAMES)
        while (!Thread.currentThread().isInterrupted) {
            val count = try {
                source.read(buffer, 0, buffer.size)
            } catch (_: Exception) {
                break
            }
            if (count < 0) break
            val samplePeak = SoundMath.peak(buffer, count)
            peak.accumulateAndGet(samplePeak) { current, next -> maxOf(current, next) }
        }
    }

    private fun stopMeter() {
        handler?.removeCallbacksAndMessages(null)
        handler = null

        val current = recorder
        recorder = null
        val currentReader = reader
        reader = null

        if (current != null) {
            currentReader?.interrupt()
            try {
                // Unblocks a pending read() so the reader thread can finish.
                current.stop()
            } catch (_: Exception) {
            }
            try {
                currentReader?.join(READER_JOIN_MS)
            } catch (_: InterruptedException) {
                Thread.currentThread().interrupt()
            }
            try {
                current.release()
            } catch (_: Exception) {
            }
        }

        peak.set(0)
    }

    private fun permissionStatus(state: PermissionState): JSObject {
        val ret = JSObject()
        ret.put("microphone", state.toString())
        return ret
    }
}
