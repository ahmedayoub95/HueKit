import XCTest
@testable import HueKit

final class HueKitTests: XCTestCase {
    func testVersionPresent() {
        XCTAssertFalse(HueKit.version.isEmpty)
    }
}
