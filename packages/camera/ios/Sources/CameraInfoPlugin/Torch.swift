import AVFoundation
import Foundation

/// The parts of `AVCaptureDevice` the torch needs, so tests can use a fake camera.
protocol TorchDevice: AnyObject {
    var hasTorch: Bool { get }
    var isTorchAvailable: Bool { get }
    func lockForConfiguration() throws
    func unlockForConfiguration()
    func setTorchModeOn(level: Float) throws
    func switchTorchOff()
}

extension AVCaptureDevice: TorchDevice {
    func switchTorchOff() {
        torchMode = .off
    }
}

enum TorchError: Error, Equatable {
    case unavailable

    var message: String {
        switch self {
        case .unavailable:
            return "This camera has no usable torch."
        }
    }
}

struct Torch {
    static let fullLevel = AVCaptureDevice.maxAvailableTorchLevel

    private let lookup: (String) -> TorchDevice?

    init(lookup: @escaping (String) -> TorchDevice? = { AVCaptureDevice(uniqueID: $0) }) {
        self.lookup = lookup
    }

    func set(id: String, enabled: Bool) throws {
        guard let device = lookup(id), device.hasTorch else {
            throw TorchError.unavailable
        }
        // The torch is unavailable while the device is too hot; switching it off always works.
        if enabled && !device.isTorchAvailable {
            throw TorchError.unavailable
        }

        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }

        if enabled {
            try device.setTorchModeOn(level: Self.fullLevel)
        } else {
            device.switchTorchOff()
        }
    }
}
