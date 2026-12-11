import XCTest
@testable import SensorsPlugin

class SensorsTests: XCTestCase {
    func testGetAvailableSensors() {
        let implementation = Sensors()
        let result = implementation.getAvailableSensors()

        XCTAssertEqual((result["sensors"] as? [Any])?.count, 0)
    }

    func testGetPermissions() {
        let implementation = Sensors()
        let permissions = implementation.getPermissions()

        XCTAssertEqual(permissions["sensors"] as? String, "granted")
    }
}
