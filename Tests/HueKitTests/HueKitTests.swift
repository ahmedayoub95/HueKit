//
//  HueKitTests.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import XCTest
@testable import HueKit

final class HueKitTests: XCTestCase {
    func testVersionPresent() {
        XCTAssertFalse(HueKit.version.isEmpty)
    }
}