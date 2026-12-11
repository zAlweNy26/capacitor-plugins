import XCTest
@testable import ConnectionPlugin

class ConnectionTests: XCTestCase {
    func testGetInfos() {
        let implementation = Connection()
        let infos = implementation.getInfos()

        XCTAssertEqual((infos["sims"] as? [Any])?.count, 0)
    }

    func testGetPermissions() {
        let implementation = Connection()
        let permissions = implementation.getPermissions()

        XCTAssertEqual(permissions["connection"] as? String, "granted")
    }
}
