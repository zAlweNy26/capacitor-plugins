import XCTest
import UIKit
@testable import BatteryPlugin

final class BatteryTests: XCTestCase {
    override func tearDown() {
        UIDevice.current.isBatteryMonitoringEnabled = false
        super.tearDown()
    }

    func testGetInfosReturnsDefaultsAndEnablesMonitoring() {
        let implementation = Battery()
        let infos = implementation.getInfos()

        XCTAssertEqual(infos["totalCapacity"] as? Int, 0)
        XCTAssertEqual(infos["technology"] as? String, "Unknown")
        XCTAssertEqual(infos["hasBattery"] as? Bool, UIDevice.current.batteryLevel >= 0)
        XCTAssertTrue(UIDevice.current.isBatteryMonitoringEnabled)
    }

    func testLevelRoundsAndClamps() {
        XCTAssertEqual(Battery.level(from: 0), 0)
        XCTAssertEqual(Battery.level(from: 0.124), 12)
        XCTAssertEqual(Battery.level(from: 0.125), 13)
        XCTAssertEqual(Battery.level(from: 0.876), 88)
        XCTAssertEqual(Battery.level(from: 1), 100)
        XCTAssertEqual(Battery.level(from: 1.5), 100)
        XCTAssertEqual(Battery.level(from: -0.5), 0)
        XCTAssertEqual(Battery.level(from: -1), 0)
    }

    func testIsCharging() {
        XCTAssertTrue(Battery.isCharging(from: .charging))
        XCTAssertTrue(Battery.isCharging(from: .full))
        XCTAssertFalse(Battery.isCharging(from: .unplugged))
        XCTAssertFalse(Battery.isCharging(from: .unknown))
    }

    func testStatusMapping() {
        XCTAssertEqual(Battery.status(from: .unknown), "UNKNOWN")
        XCTAssertEqual(Battery.status(from: .unplugged), "DISCHARGING")
        XCTAssertEqual(Battery.status(from: .charging), "CHARGING")
        XCTAssertEqual(Battery.status(from: .full), "FULL")
    }

    func testChargeModeMapping() {
        XCTAssertEqual(Battery.chargeMode(from: .unplugged), "NONE")
        XCTAssertEqual(Battery.chargeMode(from: .unknown), "UNKNOWN")
        XCTAssertEqual(Battery.chargeMode(from: .charging), "UNKNOWN")
        XCTAssertEqual(Battery.chargeMode(from: .full), "UNKNOWN")
    }

    func testBatteryDataIncludesOnlySupportedFields() {
        let data = Battery.batteryData(level: 0.42, state: .unplugged)

        XCTAssertEqual(data["level"] as? Int, 42)
        XCTAssertEqual(data["isCharging"] as? Bool, false)
        XCTAssertEqual(data["chargingTime"] as? Int, 0)
        XCTAssertEqual(data["dischargingTime"] as? Int, 0)
        XCTAssertEqual(data["status"] as? String, "DISCHARGING")
        XCTAssertEqual(data["chargeMode"] as? String, "NONE")

        let unavailableFields = [
            "currentCapacity",
            "realPercentage",
            "temperature",
            "voltage",
            "amperage",
            "wattage",
            "health"
        ]
        for field in unavailableFields {
            XCTAssertNil(data[field], "\(field) should be omitted on iOS")
        }
    }

    func testStartEmitsInitialReadingAndStopDisablesMonitoring() {
        var readings: [[String: Any]] = []
        let implementation = Battery { data in
            readings.append(data)
        }

        implementation.start()

        XCTAssertEqual(readings.count, 1)
        XCTAssertTrue(UIDevice.current.isBatteryMonitoringEnabled)

        implementation.stop()

        XCTAssertFalse(UIDevice.current.isBatteryMonitoringEnabled)
    }

    func testStartEmitsOnBatteryLevelChangeAndStopsAfterStop() {
        var readings: [[String: Any]] = []
        let implementation = Battery { data in
            readings.append(data)
        }

        implementation.start()
        XCTAssertEqual(readings.count, 1)

        NotificationCenter.default.post(name: UIDevice.batteryLevelDidChangeNotification, object: nil)
        XCTAssertEqual(readings.count, 2)

        implementation.stop()
        NotificationCenter.default.post(name: UIDevice.batteryLevelDidChangeNotification, object: nil)
        XCTAssertEqual(readings.count, 2)
    }
}
