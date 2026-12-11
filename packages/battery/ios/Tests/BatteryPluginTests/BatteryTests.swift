import XCTest
@testable import BatteryPlugin

class BatteryTests: XCTestCase {
    func testGetInfos() {
        let implementation = Battery()
        let infos = implementation.getInfos()

        XCTAssertEqual(infos["totalCapacity"] as? Int, 0)
        XCTAssertEqual(infos["technology"] as? String, "")
        XCTAssertEqual(infos["hasBattery"] as? Bool, false)
    }
}
