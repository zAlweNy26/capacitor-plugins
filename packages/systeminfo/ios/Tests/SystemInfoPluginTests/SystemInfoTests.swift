import Foundation
import XCTest
@testable import SystemInfoPlugin

final class SystemInfoTests: XCTestCase {
    func testSoftwareInfoMapsSupportedFields() {
        let info = SystemInfo.softwareInfo(
            osVersion: "17.0",
            locales: ["en-US", "it-IT"],
            timezone: "Europe/Rome",
            deviceID: "device-id",
            modelID: "iPhone15,2",
            boardName: "D73AP"
        )

        XCTAssertEqual(info["osName"] as? String, "iOS")
        XCTAssertEqual(info["osVersion"] as? String, "17.0")
        XCTAssertEqual(info["brandName"] as? String, "Apple")
        XCTAssertEqual(info["locales"] as? [String], ["en-US", "it-IT"])
        XCTAssertEqual(info["timezone"] as? String, "Europe/Rome")
        XCTAssertEqual(info["deviceID"] as? String, "device-id")
        XCTAssertEqual(info["modelID"] as? String, "iPhone15,2")
        XCTAssertEqual(info["boardName"] as? String, "D73AP")
    }

    func testSoftwareInfoOmitsUnsupportedAndUnavailableFields() {
        let info = SystemInfo.softwareInfo(
            osVersion: "17.0",
            locales: ["en-US"],
            timezone: "UTC",
            deviceID: nil,
            modelID: nil,
            boardName: nil
        )

        let omittedFields = [
            "sdkVersion",
            "sdkName",
            "securityPatch",
            "uiVersion",
            "bootloaderVersion",
            "supportedABIs",
            "deviceID",
            "modelID",
            "boardName"
        ]

        for field in omittedFields {
            XCTAssertNil(info[field], "\(field) should be omitted on iOS")
        }
    }

    func testHardwareInfoMapsSupportedFields() {
        let info = SystemInfo.hardwareInfo(
            totalRAM: 6_000_000_000,
            totalCores: 6,
            totalHDD: 128_000_000_000,
            features: ["wifi", "touchscreen"]
        )

        XCTAssertEqual(info["manufacturer"] as? String, "Apple")
        XCTAssertEqual(info["totalRAM"] as? Int64, 6_000_000_000)
        XCTAssertEqual(info["totalCores"] as? Int, 6)
        XCTAssertEqual(info["totalHDD"] as? Int64, 128_000_000_000)
        XCTAssertEqual(info["features"] as? [String], ["wifi", "touchscreen"])
    }

    func testHardwareInfoOmitsUnsupportedFields() {
        let info = SystemInfo.hardwareInfo(totalRAM: 1, totalCores: 1, totalHDD: 1, features: [])

        let omittedFields = ["modelCodeName", "cpuModel", "cpuCores", "totalSD"]

        for field in omittedFields {
            XCTAssertNil(info[field], "\(field) should be omitted on iOS")
        }
    }

    func testAssembleFeaturesAlwaysIncludesBaselineFeatures() {
        let features = SystemInfo.assembleFeatures(
            camera: false,
            microphone: false,
            nfc: false,
            gps: false,
            gamepad: false,
            faceID: false,
            touchID: false
        )

        XCTAssertEqual(features, ["wifi", "touchscreen", "speaker"])
    }

    func testAssembleFeaturesIncludesDetectedHardware() {
        let features = SystemInfo.assembleFeatures(
            camera: true,
            microphone: true,
            nfc: true,
            gps: true,
            gamepad: true,
            faceID: true,
            touchID: true
        )

        XCTAssertEqual(Set(features), Set([
            "wifi",
            "touchscreen",
            "speaker",
            "camera",
            "microphone",
            "nfc",
            "gps",
            "gamepad",
            "face",
            "fingerprint"
        ]))
    }

    func testAssembleFeaturesDistinguishesBiometryTypes() {
        let faceOnly = SystemInfo.assembleFeatures(
            camera: false,
            microphone: false,
            nfc: false,
            gps: false,
            gamepad: false,
            faceID: true,
            touchID: false
        )
        XCTAssertTrue(faceOnly.contains("face"))
        XCTAssertFalse(faceOnly.contains("fingerprint"))

        let touchOnly = SystemInfo.assembleFeatures(
            camera: false,
            microphone: false,
            nfc: false,
            gps: false,
            gamepad: false,
            faceID: false,
            touchID: true
        )
        XCTAssertFalse(touchOnly.contains("face"))
        XCTAssertTrue(touchOnly.contains("fingerprint"))
    }

    func testAssembleFeaturesExcludesPermissionGatedFeatures() {
        let features = SystemInfo.assembleFeatures(
            camera: true,
            microphone: true,
            nfc: true,
            gps: true,
            gamepad: true,
            faceID: true,
            touchID: true
        )

        XCTAssertFalse(features.contains("bluetooth"))
        XCTAssertFalse(features.contains("bluetoothLowEnergy"))
        XCTAssertFalse(features.contains("ethernet"))
    }

    func testUsedRAMCalculation() {
        XCTAssertEqual(SystemInfo.usedRAM(total: 100, available: 40), 60)
        XCTAssertEqual(SystemInfo.usedRAM(total: 100, available: 0), 100)
        XCTAssertEqual(SystemInfo.usedRAM(total: 100, available: 100), 0)
        XCTAssertEqual(SystemInfo.usedRAM(total: 100, available: 150), 0)
    }

    func testUsedHDDCalculation() {
        XCTAssertEqual(SystemInfo.usedHDD(total: 100, available: 40), 60)
        XCTAssertEqual(SystemInfo.usedHDD(total: 100, available: 0), 100)
        XCTAssertEqual(SystemInfo.usedHDD(total: 100, available: 100), 0)
        XCTAssertEqual(SystemInfo.usedHDD(total: 100, available: 150), 0)
    }

    func testRuntimeInfoIncludesOnlySupportedFields() {
        let info = SystemInfo.runtimeInfo(usedRAM: 50, usedHDD: 100)

        XCTAssertEqual(info["usedRAM"] as? Int64, 50)
        XCTAssertEqual(info["usedHDD"] as? Int64, 100)
        XCTAssertEqual(info["usedSD"] as? Int64, 0)
        XCTAssertEqual(info.count, 3)
    }

    func testGetInfosReturnsConsistentValues() {
        let info = SystemInfo().getInfos()

        XCTAssertEqual(info["osName"] as? String, "iOS")
        XCTAssertEqual(info["brandName"] as? String, "Apple")
        XCTAssertEqual(info["manufacturer"] as? String, "Apple")
        XCTAssertFalse((info["locales"] as? [String] ?? []).isEmpty)
        XCTAssertFalse((info["timezone"] as? String ?? "").isEmpty)
        XCTAssertGreaterThan(info["totalRAM"] as? Int64 ?? 0, 0)
        XCTAssertGreaterThan(info["totalCores"] as? Int ?? 0, 0)
        XCTAssertGreaterThan(info["totalHDD"] as? Int64 ?? 0, 0)

        let features = info["features"] as? [String] ?? []
        XCTAssertTrue(features.contains("wifi"))
        XCTAssertTrue(features.contains("touchscreen"))
        XCTAssertTrue(features.contains("speaker"))
        XCTAssertFalse(features.contains("bluetooth"))
        XCTAssertFalse(features.contains("bluetoothLowEnergy"))
        XCTAssertFalse(features.contains("ethernet"))
    }

    func testGetRuntimeInfoReturnsNonNegativeValues() {
        let info = SystemInfo().getRuntimeInfo()

        XCTAssertGreaterThanOrEqual(info["usedRAM"] as? Int64 ?? -1, 0)
        XCTAssertGreaterThanOrEqual(info["usedHDD"] as? Int64 ?? -1, 0)
        XCTAssertEqual(info["usedSD"] as? Int64, 0)
    }

    func testStartEmitsInitialReading() {
        var readings: [[String: Any]] = []
        let implementation = SystemInfo { readings.append($0) }

        implementation.start()
        defer { implementation.stop() }

        XCTAssertEqual(readings.count, 1)
        XCTAssertEqual(readings.first?["usedSD"] as? Int64, 0)
    }

    func testStopInvalidatesTimer() {
        var readings = 0
        let implementation = SystemInfo { _ in readings += 1 }

        implementation.start()
        XCTAssertEqual(readings, 1)

        implementation.stop()
        _ = RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.2))

        XCTAssertEqual(readings, 1)
    }
}
