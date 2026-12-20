import XCTest
@testable import CameraInfoPlugin

private final class FakeTorchDevice: TorchDevice {
    var hasTorch: Bool
    var isTorchAvailable: Bool
    var torchLevel: Float?
    var switchedOff = false
    var locked = false

    init(hasTorch: Bool, isTorchAvailable: Bool = true) {
        self.hasTorch = hasTorch
        self.isTorchAvailable = isTorchAvailable
    }

    func lockForConfiguration() throws {
        locked = true
    }

    func unlockForConfiguration() {
        locked = false
    }

    func setTorchModeOn(level: Float) throws {
        torchLevel = level
    }

    func switchTorchOff() {
        switchedOff = true
    }
}

final class TorchTests: XCTestCase {
    func testRejectsCamerasWithoutTorch() {
        let device = FakeTorchDevice(hasTorch: false)
        let torch = Torch(lookup: { _ in device })

        XCTAssertThrowsError(try torch.set(id: "rear", enabled: true)) { error in
            XCTAssertEqual(error as? TorchError, .unavailable)
        }
        XCTAssertNil(device.torchLevel)
    }

    func testRejectsUnknownCameras() {
        let torch = Torch(lookup: { _ in nil })

        XCTAssertThrowsError(try torch.set(id: "missing", enabled: true)) { error in
            XCTAssertEqual(error as? TorchError, .unavailable)
        }
    }

    func testRejectsATorchThatIsTooHot() {
        let device = FakeTorchDevice(hasTorch: true, isTorchAvailable: false)
        let torch = Torch(lookup: { _ in device })

        XCTAssertThrowsError(try torch.set(id: "rear", enabled: true)) { error in
            XCTAssertEqual(error as? TorchError, .unavailable)
        }
    }

    func testSwitchesTheTorchOnAndOff() throws {
        let device = FakeTorchDevice(hasTorch: true)
        let torch = Torch(lookup: { _ in device })

        try torch.set(id: "rear", enabled: true)
        XCTAssertEqual(device.torchLevel, Torch.fullLevel)
        XCTAssertFalse(device.locked)

        try torch.set(id: "rear", enabled: false)
        XCTAssertTrue(device.switchedOff)
        XCTAssertFalse(device.locked)
    }
}
