import AVFoundation
import XCTest
@testable import SoundPlugin

final class SoundTests: XCTestCase {
    func testAmplitudeConversion() {
        XCTAssertEqual(SoundCalculator.amplitude(fromPeakPower: 0), 32767)
        XCTAssertEqual(SoundCalculator.amplitude(fromPeakPower: -6.0206), 16384)
        XCTAssertEqual(SoundCalculator.amplitude(fromPeakPower: -160), 0)
        XCTAssertEqual(SoundCalculator.amplitude(fromPeakPower: .nan), 0)
        XCTAssertEqual(SoundCalculator.amplitude(fromPeakPower: 20), 32767)
    }

    func testDecibelConversion() {
        XCTAssertEqual(SoundCalculator.decibels(amplitude: 2700) ?? 0, 0, accuracy: 1e-9)
        XCTAssertEqual(
            SoundCalculator.decibels(amplitude: 16384) ?? 0,
            20 * log10(16384.0 / 2700.0),
            accuracy: 1e-9
        )
        XCTAssertNil(SoundCalculator.decibels(amplitude: 0))
    }

    func testPermissionStateMapping() {
        XCTAssertEqual(Sound.permissionState(from: .granted), "granted")
        XCTAssertEqual(Sound.permissionState(from: .denied), "denied")
        XCTAssertEqual(Sound.permissionState(from: .undetermined), "prompt")
    }
}
