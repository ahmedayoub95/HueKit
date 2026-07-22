//
//  HueClientLightsTests.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import XCTest
@testable import HueKit

final class HueClientLightsTests: XCTestCase {
    private let bridge = HueBridge(id: "abc123", ipAddress: "192.168.1.1")
    private let credentials = HueCredentials(applicationKey: "testKey")

    private func makeClient() -> HueClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return HueClient(bridge: bridge, credentials: credentials, urlSession: URLSession(configuration: config))
    }

    func testFetchLightsDecodes() async throws {
        MockURLProtocol.requestHandler = { request in
            XCTAssertEqual(request.value(forHTTPHeaderField: "hue-application-key"), "testKey")
            XCTAssertTrue(request.url?.path.hasSuffix("light") ?? false)
            let json = """
            {"errors":[],"data":[{
                "id":"light-1",
                "on":{"on":true},
                "dimming":{"brightness":80.0},
                "metadata":{"name":"Desk","archetype":"sultan_bulb"}
            }]}
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, json.data(using: .utf8)!)
        }

        let lights = try await makeClient().lights()
        XCTAssertEqual(lights.count, 1)
        XCTAssertEqual(lights[0].id, "light-1")
        XCTAssertEqual(lights[0].on?.on, true)
        XCTAssertEqual(lights[0].dimming?.brightness, 80.0)
        XCTAssertEqual(lights[0].metadata?.name, "Desk")
    }

    func testSetLightSendsPUT() async throws {
        MockURLProtocol.requestHandler = { request in
            XCTAssertEqual(request.httpMethod, "PUT")
            let json = #"{"errors":[],"data":[{"rid":"light-1","rtype":"light"}]}"#
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, json.data(using: .utf8)!)
        }

        let state = LightState(isOn: true, brightness: 0.8, color: .rgb(red: 255, green: 0, blue: 0))
        try await makeClient().apply(state, to: .hueLight(id: "light-1"))
    }

    func testCurrentStateFromSingleLight() async throws {
        MockURLProtocol.requestHandler = { request in
            let json = """
            {"errors":[],"data":[{
                "id":"light-1",
                "on":{"on":false},
                "dimming":{"brightness":50.0},
                "color_temperature":{"mirek":370}
            }]}
            """
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, json.data(using: .utf8)!)
        }

        let state = try await makeClient().currentState(of: .hueLight(id: "light-1"))
        XCTAssertFalse(state.isOn)
        XCTAssertEqual(state.brightness, 0.5, accuracy: 0.01)
        if case .mirek(let m) = state.color { XCTAssertEqual(m, 370) }
        else { XCTFail("expected .mirek color") }
    }

    func testServerErrorThrows() async {
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        do {
            _ = try await makeClient().lights()
            XCTFail("Expected server error")
        } catch HueError.server(let status, _) {
            XCTAssertEqual(status, 401)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}