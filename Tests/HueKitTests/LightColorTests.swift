//
//  LightColorTests.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import XCTest
@testable import HueKit

final class LightColorTests: XCTestCase {
    func testKelvinToMirek() {
        let color = LightColor.kelvin(4000)
        guard case .mirek(let m) = color else { return XCTFail("expected .mirek") }
        XCTAssertEqual(m, 250)
    }

    func testRGBRoundTripViaXY() {
        let original: LightColor = .rgb(red: 255, green: 128, blue: 0)
        guard let xy = original.xy else { return XCTFail("xy conversion failed") }
        guard let back = LightColor.xy(x: xy.x, y: xy.y).rgb else { return XCTFail("rgb conversion failed") }
        XCTAssertEqual(Double(back.red), 255, accuracy: 6)
        XCTAssertEqual(Double(back.green), 128, accuracy: 6)
        XCTAssertEqual(Double(back.blue), 0, accuracy: 6)
    }

    func testMirekHasNoXYOrRGB() {
        XCTAssertNil(LightColor.mirek(250).xy)
        XCTAssertNil(LightColor.mirek(250).rgb)
    }

    func testXYProducesRGB() {
        XCTAssertNotNil(LightColor.xy(x: 0.3, y: 0.3).rgb)
    }

    func testWhiteXY() {
        let white: LightColor = .rgb(red: 255, green: 255, blue: 255)
        guard let xy = white.xy else { return XCTFail() }
        XCTAssertEqual(xy.x, 0.3127, accuracy: 0.02)
        XCTAssertEqual(xy.y, 0.3290, accuracy: 0.02)
    }
}