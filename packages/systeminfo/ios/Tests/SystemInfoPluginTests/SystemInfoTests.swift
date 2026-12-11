import XCTest
@testable import SystemInfoPlugin

class SystemInfoTests: XCTestCase {
    func testGetInfos() {
        let implementation = SystemInfo()
        let infos = implementation.getInfos()

        XCTAssertEqual(infos["osName"] as? String, "iOS")
        XCTAssertEqual(infos["brandName"] as? String, "Apple")
        XCTAssertEqual(infos["manufacturer"] as? String, "Apple")
    }
}
