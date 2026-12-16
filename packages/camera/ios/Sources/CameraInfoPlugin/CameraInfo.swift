import AVFoundation
import Foundation

@objc public class CameraInfo: NSObject {
    private static let deviceTypes: [AVCaptureDevice.DeviceType] = [
        .builtInWideAngleCamera,
        .builtInUltraWideCamera,
        .builtInTelephotoCamera,
        .builtInDualCamera,
        .builtInDualWideCamera,
        .builtInTripleCamera,
        .builtInTrueDepthCamera
    ]

    @objc public func getInfos() -> [String: Any] {
        let discoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: Self.deviceTypes,
            mediaType: .video,
            position: .unspecified
        )

        let cameras: [[String: Any]] = discoverySession.devices.map { device in
            var payload: [String: Any] = [
                "id": device.uniqueID,
                "facing": Self.facingName(device.position)
            ]

            let photos = Self.photoResolutions(for: device)
            if let maxPhoto = photos.first {
                payload["maxPhotoResolution"] = maxPhoto
            }
            if !photos.isEmpty {
                payload["photoResolutions"] = photos
            }

            let videos = Self.videoResolutions(for: device)
            if let first = videos.first,
               let width = first["width"] as? Int,
               let height = first["height"] as? Int {
                payload["maxVideoResolution"] = ["width": width, "height": height]
            }
            if !videos.isEmpty {
                payload["videoResolutions"] = videos
            }

            payload["flashAvailable"] = device.hasFlash
            payload["torchAvailable"] = device.hasTorch
            payload["minZoom"] = Double(device.minAvailableVideoZoomFactor)
            payload["maxZoom"] = Double(device.maxAvailableVideoZoomFactor)

            let stabilizationModes: [AVCaptureVideoStabilizationMode] = [.standard, .cinematic]
            payload["videoStabilization"] = device.formats.contains { format in
                stabilizationModes.contains { format.isVideoStabilizationModeSupported($0) }
            }
            payload["videoHdr"] = device.formats.contains { $0.isVideoHDRSupported }

            if !device.constituentDevices.isEmpty {
                payload["physicalCameraIds"] = device.constituentDevices.map { $0.uniqueID }
            }

            return payload
        }

        return ["cameras": cameras]
    }

    static func facingName(_ position: AVCaptureDevice.Position) -> String {
        switch position {
        case .back:
            return "back"
        case .front:
            return "front"
        default:
            return "unknown"
        }
    }

    static func photoResolutions(for device: AVCaptureDevice) -> [[String: Int]] {
        var dimensions: [(width: Int, height: Int)] = []

        for format in device.formats {
            let supportedDimensions = format.supportedMaxPhotoDimensions
            if supportedDimensions.isEmpty {
                let current = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
                dimensions.append((width: Int(current.width), height: Int(current.height)))
            } else {
                for current in supportedDimensions {
                    dimensions.append((width: Int(current.width), height: Int(current.height)))
                }
            }
        }

        return sortedUniquePhotoResolutions(dimensions).compactMap {
            resolutionPayload(width: $0.width, height: $0.height)
        }
    }

    static func videoResolutions(for device: AVCaptureDevice) -> [[String: Any]] {
        let entries: [(width: Int, height: Int, maxFrameRate: Double?)] = device.formats.map { format in
            let dimensions = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
            let frameRates = format.videoSupportedFrameRateRanges.map { Double($0.maxFrameRate) }
            return (
                width: Int(dimensions.width),
                height: Int(dimensions.height),
                maxFrameRate: highestFrameRate(frameRates)
            )
        }

        return mergedVideoResolutions(entries).compactMap { entry in
            guard let resolution = resolutionPayload(
                width: entry.width,
                height: entry.height
            ) else {
                return nil
            }

            var payload: [String: Any] = [
                "width": resolution["width"] ?? entry.width,
                "height": resolution["height"] ?? entry.height
            ]
            if let frameRate = entry.maxFrameRate {
                payload["maxFrameRate"] = frameRate
            }
            return payload
        }
    }

    static func sortedUniquePhotoResolutions(
        _ entries: [(width: Int, height: Int)]
    ) -> [(width: Int, height: Int)] {
        var unique: [String: (width: Int, height: Int)] = [:]

        for entry in entries where entry.width > 0 && entry.height > 0 {
            unique["\(entry.width)x\(entry.height)"] = entry
        }

        return unique.values.sorted {
            let areaA = $0.width * $0.height
            let areaB = $1.width * $1.height
            if areaA != areaB {
                return areaA > areaB
            }
            if $0.width != $1.width {
                return $0.width > $1.width
            }
            return $0.height > $1.height
        }
    }

    static func mergedVideoResolutions(
        _ entries: [(width: Int, height: Int, maxFrameRate: Double?)]
    ) -> [(width: Int, height: Int, maxFrameRate: Double?)] {
        var merged: [String: (width: Int, height: Int, maxFrameRate: Double?)] = [:]

        for entry in entries where entry.width > 0 && entry.height > 0 {
            let key = "\(entry.width)x\(entry.height)"
            if let existing = merged[key] {
                let bestFrameRate = highestFrameRate(
                    [existing.maxFrameRate, entry.maxFrameRate].compactMap { $0 }
                )
                merged[key] = (
                    width: existing.width,
                    height: existing.height,
                    maxFrameRate: bestFrameRate
                )
            } else {
                merged[key] = entry
            }
        }

        return merged.values.sorted {
            let areaA = $0.width * $0.height
            let areaB = $1.width * $1.height
            if areaA != areaB {
                return areaA > areaB
            }
            if $0.width != $1.width {
                return $0.width > $1.width
            }
            return $0.height > $1.height
        }
    }

    static func highestFrameRate(_ rates: [Double]) -> Double? {
        return rates.filter { $0.isFinite && $0 > 0 }.max()
    }

    static func resolutionPayload(width: Int, height: Int) -> [String: Int]? {
        guard width > 0, height > 0 else {
            return nil
        }

        return ["width": width, "height": height]
    }
}
