package com.danyalwe.capacitor.camera

import android.content.Context
import android.graphics.ImageFormat
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.hardware.camera2.params.DynamicRangeProfiles
import android.hardware.camera2.params.StreamConfigurationMap
import android.media.MediaRecorder
import android.os.Build
import android.util.Size
import com.getcapacitor.JSArray
import com.getcapacitor.JSObject

class CameraInfo(private val context: Context) {
    fun getInfos(): JSObject {
        val result = JSObject()
        val cameras = JSArray()
        val manager = context.getSystemService(Context.CAMERA_SERVICE) as? CameraManager

        if (manager == null) {
            result.put("cameras", cameras)
            return result
        }

        val logicalIds = try {
            manager.cameraIdList.toList()
        } catch (_: Exception) {
            emptyList()
        }

        val allIds = LinkedHashSet(logicalIds)
        for (id in logicalIds) {
            try {
                val characteristics = manager.getCameraCharacteristics(id)
                logicalPhysicalIds(characteristics).forEach { allIds.add(it) }
            } catch (_: Exception) {
                // Skip unavailable logical camera metadata.
            }
        }

        for (id in allIds) {
            val characteristics = try {
                manager.getCameraCharacteristics(id)
            } catch (_: Exception) {
                if (id in logicalIds) {
                    cameras.put(unknownCamera(id))
                }
                continue
            }

            cameras.put(cameraJson(id, characteristics))
        }

        result.put("cameras", cameras)
        return result
    }

    private fun cameraJson(id: String, characteristics: CameraCharacteristics): JSObject {
        val camera = JSObject()
        camera.put("id", id)
        camera.put("facing", facingName(characteristics.get(CameraCharacteristics.LENS_FACING)))

        val streamConfigMap = characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
        val photoSizes = streamConfigMap?.let { collectPhotoSizes(it) }.orEmpty()
        val hasHighResolutionSizes = streamConfigMap?.let { hasHighResolutionOutputSizes(it) } ?: false
        val videoSizes = streamConfigMap?.let { collectVideoSizes(it) }.orEmpty()

        if (photoSizes.isNotEmpty()) {
            camera.put("maxPhotoResolution", resolutionJson(photoSizes.first()))
            camera.put("photoResolutions", resolutionArray(photoSizes))
        }

        if (videoSizes.isNotEmpty()) {
            camera.put("maxVideoResolution", resolutionJson(videoSizes.first()))
            camera.put("videoResolutions", videoResolutionArray(streamConfigMap, videoSizes))
        }

        characteristics.get(CameraCharacteristics.FLASH_INFO_AVAILABLE)?.let { available ->
            camera.put("flashAvailable", available)
            camera.put("torchAvailable", available)
        }

        characteristics.get(CameraCharacteristics.SCALER_AVAILABLE_MAX_DIGITAL_ZOOM)?.let { maxZoom ->
            camera.put("minZoom", 1.0)
            camera.put("maxZoom", maxZoom.toDouble())
        }

        characteristics.get(CameraCharacteristics.CONTROL_AVAILABLE_VIDEO_STABILIZATION_MODES)?.let { modes ->
            camera.put(
                "videoStabilization",
                modes.any { it != CameraCharacteristics.CONTROL_VIDEO_STABILIZATION_MODE_OFF }
            )
        }

        characteristics.get(CameraCharacteristics.LENS_INFO_AVAILABLE_OPTICAL_STABILIZATION)?.let { modes ->
            camera.put(
                "opticalStabilization",
                modes.any { it != CameraCharacteristics.LENS_OPTICAL_STABILIZATION_MODE_OFF }
            )
        }

        val capabilities = characteristics.get(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES)
        camera.put("videoHdr", hasVideoHdr(characteristics, capabilities))

        val physicalIds = logicalPhysicalIds(characteristics)
        if (physicalIds.isNotEmpty()) {
            val ids = JSArray()
            physicalIds.forEach { ids.put(it) }
            camera.put("physicalCameraIds", ids)
        }

        sensorJson(characteristics, capabilities, hasHighResolutionSizes)?.let { sensor ->
            camera.put("sensor", sensor)
        }

        return camera
    }

    private fun unknownCamera(id: String): JSObject {
        val camera = JSObject()
        camera.put("id", id)
        camera.put("facing", "unknown")
        return camera
    }

    private fun collectPhotoSizes(map: StreamConfigurationMap): List<CameraSize> {
        val sizes = mutableListOf<CameraSize>()

        try {
            map.getOutputSizes(ImageFormat.JPEG)?.forEach { sizes.add(it.toCameraSize()) }
        } catch (_: Exception) {
            // Ignore unavailable JPEG sizes.
        }

        try {
            map.getHighResolutionOutputSizes(ImageFormat.JPEG)?.forEach { sizes.add(it.toCameraSize()) }
        } catch (_: Exception) {
            // Ignore unavailable high-resolution sizes.
        }

        return CameraInfoUtils.sortUniqueSizes(sizes)
    }

    private fun hasHighResolutionOutputSizes(map: StreamConfigurationMap): Boolean {
        return try {
            !map.getHighResolutionOutputSizes(ImageFormat.JPEG).isNullOrEmpty()
        } catch (_: Exception) {
            false
        }
    }

    private fun collectVideoSizes(map: StreamConfigurationMap): List<CameraSize> {
        return try {
            CameraInfoUtils.sortUniqueSizes(
                map.getOutputSizes(MediaRecorder::class.java)?.map { it.toCameraSize() }.orEmpty()
            )
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun videoResolutionArray(
        map: StreamConfigurationMap?,
        sizes: List<CameraSize>
    ): JSArray {
        val resolutions = JSArray()

        for (size in sizes) {
            val resolution = resolutionJson(size)
            val frameRate = maxFrameRate(map, size)
            if (frameRate != null) {
                resolution.put("maxFrameRate", frameRate)
            }
            resolutions.put(resolution)
        }

        return resolutions
    }

    private fun maxFrameRate(map: StreamConfigurationMap?, size: CameraSize): Double? {
        if (map == null) return null

        val duration = try {
            map.getOutputMinFrameDuration(
                MediaRecorder::class.java,
                Size(size.width, size.height)
            )
        } catch (_: Exception) {
            null
        }

        return CameraInfoUtils.maxFrameRate(duration)
    }

    private fun resolutionArray(sizes: List<CameraSize>): JSArray {
        val resolutions = JSArray()
        sizes.forEach { resolutions.put(resolutionJson(it)) }
        return resolutions
    }

    private fun resolutionJson(size: CameraSize): JSObject {
        val resolution = JSObject()
        resolution.put("width", size.width)
        resolution.put("height", size.height)
        return resolution
    }

    private fun sensorJson(
        characteristics: CameraCharacteristics,
        capabilities: IntArray?,
        hasHighResolutionSizes: Boolean
    ): JSObject? {
        val sensor = JSObject()

        characteristics.get(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE)?.let { size ->
            val physicalSize = JSObject()
            physicalSize.put("width", size.width.toDouble())
            physicalSize.put("height", size.height.toDouble())
            sensor.put("physicalSizeMm", physicalSize)
        }

        characteristics.get(CameraCharacteristics.SENSOR_INFO_PIXEL_ARRAY_SIZE)?.let { size ->
            sensor.put("pixelArraySize", resolutionJson(size.toCameraSize()))
        }

        characteristics.get(CameraCharacteristics.SENSOR_INFO_PRE_CORRECTION_ACTIVE_ARRAY_SIZE)?.let { rect ->
            sensor.put(
                "activeArraySize",
                resolutionJson(CameraSize(rect.width(), rect.height()))
            )
        }

        characteristics.get(CameraCharacteristics.SENSOR_ORIENTATION)?.let { orientation ->
            sensor.put("orientationDegrees", orientation)
        }

        characteristics.get(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)
            ?.takeIf { it.isNotEmpty() }
            ?.let { focalLengths ->
                val values = JSArray()
                focalLengths.forEach { values.put(it.toDouble()) }
                sensor.put("focalLengthsMm", values)
            }

        characteristics.get(CameraCharacteristics.LENS_INFO_AVAILABLE_APERTURES)
            ?.takeIf { it.isNotEmpty() }
            ?.let { apertures ->
                val values = JSArray()
                apertures.forEach { values.put(it.toDouble()) }
                sensor.put("apertures", values)
            }

        characteristics.get(CameraCharacteristics.LENS_INFO_MINIMUM_FOCUS_DISTANCE)
            ?.takeIf { it > 0f }
            ?.let { distance ->
                sensor.put("minFocusDistanceDiopters", distance.toDouble())
            }

        characteristics.get(CameraCharacteristics.INFO_SUPPORTED_HARDWARE_LEVEL)?.let { level ->
            sensor.put("hardwareLevel", hardwareLevelName(level))
        }

        capabilities?.let { available ->
            val capability = JSObject()
            capability.put(
                "manualSensor",
                available.contains(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES_MANUAL_SENSOR)
            )
            capability.put(
                "raw",
                available.contains(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES_RAW)
            )
            capability.put(
                "depth",
                available.contains(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES_DEPTH_OUTPUT)
            )
            capability.put("highResolution", hasHighResolutionSizes)
            sensor.put("capabilities", capability)
        }

        return if (sensor.length() > 0) sensor else null
    }

    private fun hasVideoHdr(
        characteristics: CameraCharacteristics,
        capabilities: IntArray?
    ): Boolean {
        val hasTenBit = capabilities?.contains(
            CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES_DYNAMIC_RANGE_TEN_BIT
        ) == true

        if (!hasTenBit) return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true

        return try {
            val profiles = characteristics.get(
                CameraCharacteristics.REQUEST_AVAILABLE_DYNAMIC_RANGE_PROFILES
            )
            val supported = profiles?.supportedProfiles
            if (supported.isNullOrEmpty()) {
                true
            } else {
                supported.any {
                    it == DynamicRangeProfiles.HLG10 || it == DynamicRangeProfiles.HDR10
                }
            }
        } catch (_: Exception) {
            true
        }
    }

    private fun logicalPhysicalIds(characteristics: CameraCharacteristics): List<String> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return emptyList()

        return try {
            characteristics.physicalCameraIds.toList()
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun facingName(facing: Int?): String = when (facing) {
        CameraCharacteristics.LENS_FACING_BACK -> "back"
        CameraCharacteristics.LENS_FACING_FRONT -> "front"
        CameraCharacteristics.LENS_FACING_EXTERNAL -> "external"
        else -> "unknown"
    }

    private fun hardwareLevelName(level: Int): String = when (level) {
        CameraCharacteristics.INFO_SUPPORTED_HARDWARE_LEVEL_LEGACY -> "legacy"
        CameraCharacteristics.INFO_SUPPORTED_HARDWARE_LEVEL_LIMITED -> "limited"
        CameraCharacteristics.INFO_SUPPORTED_HARDWARE_LEVEL_FULL -> "full"
        CameraCharacteristics.INFO_SUPPORTED_HARDWARE_LEVEL_3 -> "level_3"
        CameraCharacteristics.INFO_SUPPORTED_HARDWARE_LEVEL_EXTERNAL -> "external"
        else -> "unknown"
    }

    private fun Size.toCameraSize(): CameraSize = CameraSize(width, height)
}
