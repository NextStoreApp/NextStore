import XCTest
@testable import NextStoreKit

final class AccentContrastTests: XCTestCase {
    func testLightAccentUsesDarkForeground() {
        XCTAssertTrue(AccentContrast.prefersDarkForeground(red: 25.0 / 255, green: 211.0 / 255, blue: 181.0 / 255))
        XCTAssertTrue(AccentContrast.prefersDarkForeground(red: 1, green: 1, blue: 1))
    }

    func testDarkAccentUsesLightForeground() {
        XCTAssertFalse(AccentContrast.prefersDarkForeground(red: 164.0 / 255, green: 5.0 / 255, blue: 250.0 / 255))
        XCTAssertFalse(AccentContrast.prefersDarkForeground(red: 0, green: 0, blue: 0))
    }

    func testGraySwitchesNearTheEqualContrastPoint() {
        XCTAssertFalse(AccentContrast.prefersDarkForeground(red: 0.46, green: 0.46, blue: 0.46))
        XCTAssertTrue(AccentContrast.prefersDarkForeground(red: 0.47, green: 0.47, blue: 0.47))
    }

    func testReadableAccentIsNotChanged() {
        let adjusted = AccentContrast.readableForeground((0, 0, 1), on: (1, 1, 1))
        XCTAssertEqual(adjusted.red, 0)
        XCTAssertEqual(adjusted.green, 0)
        XCTAssertEqual(adjusted.blue, 1)
    }

    func testWhiteAccentIsDarkenedOnWhite() {
        let adjusted = AccentContrast.readableForeground((1, 1, 1), on: (1, 1, 1))
        XCTAssertEqual(adjusted.red, 0.465, accuracy: 0.002)
        XCTAssertEqual(adjusted.red, adjusted.green)
        XCTAssertEqual(adjusted.red, adjusted.blue)
    }

    func testBlackAccentIsLightenedOnBlack() {
        let adjusted = AccentContrast.readableForeground((0, 0, 0), on: (0, 0, 0))
        XCTAssertEqual(adjusted.red, 0.455, accuracy: 0.002)
        XCTAssertEqual(adjusted.red, adjusted.green)
        XCTAssertEqual(adjusted.red, adjusted.blue)
    }
}
