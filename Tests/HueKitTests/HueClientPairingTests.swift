//
//  HueClientPairingTests.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import XCTest
@testable import HueKit

final class HueClientPairingTests: XCTestCase {
    private let bridge = HueBridge(id: "abc123", ipAddress: "192.168.1.1")

    private func makeSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: config)
    }

    func testPairReturnsCredentialsOnSuccess() async throws {
        MockURLProtocol.requestHandler = { _ in
            let response = HTTPURLResponse(url: URL(string: "https://192.168.1.1/api")!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            let body = #"[{"success":{"username":"myAppKey","clientkey":"myClientKey"}}]"#
            return (response, body.data(using: .utf8)!)
        }

        let creds = try await bridge.pair(urlSession: makeSession())
        XCTAssertEqual(creds.applicationKey, "myAppKey")
        XCTAssertEqual(creds.clientKey, "myClientKey")
    }

    func testPairThrowsAfterTimeout() async {
        MockURLProtocol.requestHandler = { _ in
            let response = HTTPURLResponse(url: URL(string: "https://192.168.1.1/api")!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            let body = #"[{"error":{"type":101,"description":"link button not pressed","address":""}}]"#
            return (response, body.data(using: .utf8)!)
        }

        do {
            _ = try await bridge.pair(pollInterval: 0.01, timeout: 0.05, urlSession: makeSession())
            XCTFail("Expected linkButtonNotPressed")
        } catch HueError.linkButtonNotPressed {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testPairThrowsOnNonLinkError() async {
        MockURLProtocol.requestHandler = { _ in
            let response = HTTPURLResponse(url: URL(string: "https://192.168.1.1/api")!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            let body = #"[{"error":{"type":7,"description":"invalid value","address":""}}]"#
            return (response, body.data(using: .utf8)!)
        }

        do {
            _ = try await bridge.pair(urlSession: makeSession())
            XCTFail("Expected server error")
        } catch HueError.server {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}