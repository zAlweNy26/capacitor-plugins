import AVFoundation
import XCTest
@testable import SoundPlugin

final class SoundTests: XCTestCase {
    func testAmplitudeConversion() {
        XCTAssertEqual(SoundCalculator.amplitude(fromLinearPeak: 1), 32767)
        XCTAssertEqual(SoundCalculator.amplitude(fromLinearPeak: 0.5), 16384)
        XCTAssertEqual(SoundCalculator.amplitude(fromLinearPeak: 0), 0)
        XCTAssertEqual(SoundCalculator.amplitude(fromLinearPeak: .nan), 0)
        XCTAssertEqual(SoundCalculator.amplitude(fromLinearPeak: 10), 32767)
        XCTAssertEqual(SoundCalculator.amplitude(fromLinearPeak: -1), 0)
    }

    func testPeakIsTheLargestAbsoluteSample() {
        XCTAssertEqual(SoundCalculator.peak(of: [0.1, -0.5, 0.25]), 0.5)
        XCTAssertEqual(SoundCalculator.peak(of: [Float.nan, 0.2]), 0.2)
        XCTAssertEqual(SoundCalculator.peak(of: [Float]()), 0)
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

    func testIntervalIsClampedAndDefaultsTo250Milliseconds() {
        XCTAssertEqual(SoundCalculator.interval(milliseconds: nil), 0.25, accuracy: 1e-9)
        XCTAssertEqual(SoundCalculator.interval(milliseconds: 100), 0.1, accuracy: 1e-9)
        XCTAssertEqual(SoundCalculator.interval(milliseconds: 10), 0.05, accuracy: 1e-9)
        XCTAssertEqual(SoundCalculator.interval(milliseconds: 60000), 5, accuracy: 1e-9)
    }

    func testPermissionStateMapping() {
        XCTAssertEqual(Sound.permissionState(from: .granted), "granted")
        XCTAssertEqual(Sound.permissionState(from: .denied), "denied")
        XCTAssertEqual(Sound.permissionState(from: .undetermined), "prompt")
    }
}
