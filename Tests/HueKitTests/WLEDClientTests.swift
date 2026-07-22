//
//  WLEDClientTests.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import XCTest
@testable import HueKit

final class WLEDClientTests: XCTestCase {
    private let device = WLEDDevice(ipAddress: "192.168.1.50", id: "wled-01", name: "Test Strip")

    private func makeClient() -> WLEDClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return WLEDClient(device: device, urlSession: URLSession(configuration: config))
    }

    func testCurrentStateDecodes() async throws {
        let json = #"{"on":true,"bri":200,"seg":[{"id":0,"col":[[255,128,0]],"on":true,"bri":200}]}"#
        MockURLProtocol.requestHandler = { request in
            XCTAssertTrue(request.url?.absoluteString.contains("json/state") ?? false)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, json.data(using: .utf8)!)
        }

        let state = try await makeClient().currentState(of: .defaultTarget)
        XCTAssertTrue(state.isOn)
        XCTAssertEqual(state.brightness, Double(200) / 255.0, accuracy: 0.01)
        if case .rgb(let r, let g, let b) = state.color {
            XCTAssertEqual(r, 255); XCTAssertEqual(g, 128); XCTAssertEqual(b, 0)
        } else {
            XCTFail("expected .rgb color")
        }
    }

    func testApplyDefaultTargetPostsJSON() async throws {
        MockURLProtocol.requestHandler = { request in
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertTrue(request.url?.absoluteString.contains("json/state") ?? false)

            // Verify body contains on/bri
            let body = try! JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as! [String: Any]
            XCTAssertEqual(body["on"] as? Bool, true)
            XCTAssertNotNil(body["bri"])

            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        let state = LightState(isOn: true, brightness: 0.5, color: .rgb(red: 0, green: 255, blue: 0))
        try await makeClient().apply(state, to: .defaultTarget)
    }

    func testApplySegmentTarget() async throws {
        MockURLProtocol.requestHandler = { request in
            let body = try! JSONSerialization.jsonObject(with: request.httpBody ?? Data()) as! [String: Any]
            let segs = body["seg"] as? [[String: Any]]
            XCTAssertEqual(segs?.first?["id"] as? Int, 2)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        let state = LightState(isOn: true, brightness: 1.0)
        try await makeClient().apply(state, to: .wledSegment(id: 2))
    }

    func testMirekColorThrowsUnsupported() async {
        let state = LightState(isOn: true, brightness: 1.0, color: .mirek(250))
        do {
            try await makeClient().apply(state, to: .defaultTarget)
            XCTFail("Expected unsupportedColorRepresentation")
        } catch WLEDError.unsupportedColorRepresentation {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testHueLightTargetThrowsUnsupported() async {
        let state = LightState(isOn: true, brightness: 1.0)
        do {
            try await makeClient().apply(state, to: .hueLight(id: "x"))
            XCTFail("Expected unsupportedTarget")
        } catch is LightControllerError {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testServerErrorThrows() async {
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        do {
            _ = try await makeClient().getState()
            XCTFail("Expected server error")
        } catch WLEDError.server(let status, _) {
            XCTAssertEqual(status, 500)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}