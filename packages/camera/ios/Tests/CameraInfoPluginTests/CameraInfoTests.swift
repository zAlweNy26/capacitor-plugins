import XCTest
@testable import CameraInfoPlugin

final class CameraInfoTests: XCTestCase {
    func testFacingNameMapsPositions() {
        XCTAssertEqual(CameraInfo.facingName(.back), "back")
        XCTAssertEqual(CameraInfo.facingName(.front), "front")
        XCTAssertEqual(CameraInfo.facingName(.unspecified), "unknown")
    }

    func testResolutionPayloadOmitsInvalidSizes() {
        XCTAssertNil(CameraInfo.resolutionPayload(width: 0, height: 1080))
        XCTAssertNil(CameraInfo.resolutionPayload(width: 1920, height: 0))

        let payload = CameraInfo.resolutionPayload(width: 4032, height: 3024)
        XCTAssertEqual(payload?["width"], 4032)
        XCTAssertEqual(payload?["height"], 3024)
    }

    func testSortedUniquePhotoResolutions() {
        let sorted = CameraInfo.sortedUniquePhotoResolutions([
            (width: 1920, height: 1080),
            (width: 4032, height: 3024),
            (width: 4032, height: 3024),
            (width: 0, height: 1080)
        ])

        XCTAssertEqual(sorted.count, 2)
        XCTAssertEqual(sorted[0].width, 4032)
        XCTAssertEqual(sorted[0].height, 3024)
        XCTAssertEqual(sorted[1].width, 1920)
        XCTAssertEqual(sorted[1].height, 1080)
    }

    func testMergedVideoResolutionsKeepsHighestFrameRate() {
        let merged = CameraInfo.mergedVideoResolutions([
            (width: 3840, height: 2160, maxFrameRate: 30.0),
            (width: 3840, height: 2160, maxFrameRate: 60.0),
            (width: 1920, height: 1080, maxFrameRate: 120.0)
        ])

        XCTAssertEqual(merged.count, 2)
        XCTAssertEqual(merged[0].width, 3840)
        XCTAssertEqual(merged[0].maxFrameRate, 60.0)
        XCTAssertEqual(merged[1].maxFrameRate, 120.0)
    }

    func testHighestFrameRateIgnoresInvalidValues() {
        XCTAssertEqual(CameraInfo.highestFrameRate([24.0, 0.0, -1.0, 60.0]), 60.0)
        XCTAssertNil(CameraInfo.highestFrameRate([]))
    }

    func testGetInfosReturnsCamerasList() {
        let info = CameraInfo().getInfos()

        XCTAssertNotNil(info["cameras"] as? [[String: Any]])
    }
}
