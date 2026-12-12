import AVFoundation
import CoreLocation
import CoreNFC
import Darwin
import Foundation
import GameController
import LocalAuthentication
import UIKit

@objc public class SystemInfo: NSObject {
    static let runtimeChangeEvent = "runtimeChange"

    private static let hostPort: mach_port_t = mach_host_self()

    private var timer: Timer?
    private let notify: ([String: Any]) -> Void

    init(notify: @escaping ([String: Any]) -> Void = { _ in }) {
        self.notify = notify
        super.init()
    }

    @objc public func getInfos() -> [String: Any] {
        var infos = softwareInfo()
        infos.merge(hardwareInfo()) { _, hardware in hardware }
        return infos
    }

    @objc public func start() {
        stop()
        emitRuntimeChange()

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.emitRuntimeChange()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    @objc public func stop() {
        timer?.invalidate()
        timer = nil
    }

    func getRuntimeInfo() -> [String: Any] {
        Self.runtimeInfo(
            usedRAM: Self.currentUsedRAM(),
            usedHDD: Self.currentUsedHDD()
        )
    }

    // MARK: - Software information

    func softwareInfo() -> [String: Any] {
        Self.softwareInfo(
            osVersion: UIDevice.current.systemVersion,
            locales: Locale.preferredLanguages,
            timezone: TimeZone.current.identifier,
            deviceID: UIDevice.current.identifierForVendor?.uuidString,
            modelID: Self.sysctlString("hw.machine"),
            boardName: Self.sysctlString("hw.model")
        )
    }

    static func softwareInfo(
        osVersion: String,
        locales: [String],
        timezone: String,
        deviceID: String?,
        modelID: String?,
        boardName: String?
    ) -> [String: Any] {
        var info: [String: Any] = [
            "osName": "iOS",
            "osVersion": osVersion,
            "brandName": "Apple",
            "locales": locales,
            "timezone": timezone
        ]

        if let deviceID = deviceID {
            info["deviceID"] = deviceID
        }
        if let modelID = modelID {
            info["modelID"] = modelID
        }
        if let boardName = boardName {
            info["boardName"] = boardName
        }

        return info
    }

    static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else {
            return nil
        }

        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else {
            return nil
        }

        return String(cString: buffer)
    }

    // MARK: - Hardware information

    func hardwareInfo() -> [String: Any] {
        let processInfo = ProcessInfo.processInfo
        let disk = Self.diskCapacity()

        return Self.hardwareInfo(
            totalRAM: Int64(processInfo.physicalMemory),
            totalCores: processInfo.activeProcessorCount,
            totalHDD: disk.total,
            features: features()
        )
    }

    static func hardwareInfo(
        totalRAM: Int64,
        totalCores: Int,
        totalHDD: Int64,
        features: [String]
    ) -> [String: Any] {
        return [
            "manufacturer": "Apple",
            "totalRAM": totalRAM,
            "totalCores": totalCores,
            "totalHDD": totalHDD,
            "features": features
        ]
    }

    // MARK: - Features

    func features() -> [String] {
        let biometry = Self.biometryAvailability()

        return Self.assembleFeatures(
            camera: UIImagePickerController.isSourceTypeAvailable(.camera),
            microphone: AVAudioSession.sharedInstance().isInputAvailable,
            nfc: NFCNDEFReaderSession.readingAvailable,
            gps: CLLocationManager.locationServicesEnabled(),
            gamepad: !GCController.controllers().isEmpty,
            faceID: biometry.face,
            touchID: biometry.fingerprint
        )
    }

    static func assembleFeatures(
        camera: Bool,
        microphone: Bool,
        nfc: Bool,
        gps: Bool,
        gamepad: Bool,
        faceID: Bool,
        touchID: Bool
    ) -> [String] {
        var features = ["wifi", "touchscreen", "speaker"]

        if camera {
            features.append("camera")
        }
        if microphone {
            features.append("microphone")
        }
        if nfc {
            features.append("nfc")
        }
        if gps {
            features.append("gps")
        }
        if gamepad {
            features.append("gamepad")
        }
        if faceID {
            features.append("face")
        }
        if touchID {
            features.append("fingerprint")
        }

        return features
    }

    static func biometryAvailability() -> (face: Bool, fingerprint: Bool) {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return (false, false)
        }

        switch context.biometryType {
        case .faceID:
            return (true, false)
        case .touchID:
            return (false, true)
        default:
            return (false, false)
        }
    }

    // MARK: - Runtime information

    private func emitRuntimeChange() {
        notify(getRuntimeInfo())
    }

    static func runtimeInfo(usedRAM: Int64, usedHDD: Int64) -> [String: Any] {
        return [
            "usedRAM": usedRAM,
            "usedHDD": usedHDD,
            "usedSD": Int64(0)
        ]
    }

    static func usedRAM(total: Int64, available: Int64) -> Int64 {
        return max(0, total - available)
    }

    static func usedHDD(total: Int64, available: Int64) -> Int64 {
        return max(0, total - available)
    }

    private static func currentUsedRAM() -> Int64 {
        return usedRAM(
            total: Int64(ProcessInfo.processInfo.physicalMemory),
            available: currentAvailableRAM()
        )
    }

    private static func currentAvailableRAM() -> Int64 {
        var stats = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)

        let result = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { reboundPointer in
                host_statistics64(hostPort, HOST_VM_INFO64, reboundPointer, &count)
            }
        }

        var pageSize: vm_size_t = 0
        guard result == KERN_SUCCESS, host_page_size(hostPort, &pageSize) == KERN_SUCCESS else {
            return 0
        }

        return Int64(UInt64(stats.free_count) * UInt64(pageSize))
    }

    private static func currentUsedHDD() -> Int64 {
        let disk = diskCapacity()
        return usedHDD(total: disk.total, available: disk.available)
    }

    static func diskCapacity() -> (total: Int64, available: Int64) {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let keys: Set<URLResourceKey> = [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ]

        guard let values = try? url.resourceValues(forKeys: keys) else {
            return (0, 0)
        }

        let total = Int64(values.volumeTotalCapacity ?? 0)
        let available = values.volumeAvailableCapacityForImportantUsage
            ?? Int64(values.volumeAvailableCapacity ?? 0)

        return (max(0, total), max(0, available))
    }
}
