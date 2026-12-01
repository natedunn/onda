import XCTest
@testable import Onda

final class OndaTests: XCTestCase {
  func testBuildVersionComparison() {
    XCTAssertTrue(BuildVersion.isOlder("261201.0930", than: "261201.1430"))
    XCTAssertFalse(BuildVersion.isOlder("261201.1430", than: "261201.1430"))
    XCTAssertFalse(BuildVersion.isOlder("261202.0001", than: "261201.2359"))
    XCTAssertTrue(BuildVersion.isOlder("1", than: "261201.0001"))
  }
}
