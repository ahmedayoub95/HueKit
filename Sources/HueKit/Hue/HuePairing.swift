//
//  HuePairing.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

extension HueBridge {
    /// Polls the bridge pairing endpoint until the link button is pressed or the timeout expires.
    public func pair(
        appName: String = "HueKit",
        deviceName: String = "HueKitDevice",
        pollInterval: TimeInterval = 1.5,
        timeout: TimeInterval = 30,
        urlSession: URLSession? = nil
    ) async throws -> HueCredentials {
        let session = urlSession ?? makeHueURLSession(bridgeHost: ipAddress, bridgeID: id)
        let registerURL = URL(string: "https://\(ipAddress)/api")!
        let bodyData = try JSONEncoder().encode(
            HueRegisterRequest(devicetype: "\(appName)#\(deviceName)", generateclientkey: true)
        )
        let intervalNanos = UInt64(pollInterval * 1_000_000_000)
        let deadline = Date().addingTimeInterval(timeout)

        while Date() < deadline {
            var request = URLRequest(url: registerURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = bodyData

            let (data, _) = try await session.data(for: request)
            let entries = try JSONDecoder().decode([HueRegisterResponseEntry].self, from: data)

            for entry in entries {
                if let success = entry.success {
                    return HueCredentials(applicationKey: success.username, clientKey: success.clientkey)
                }
                if let error = entry.error {
                    guard error.type == 101 else {
                        throw HueError.server(status: error.type, body: error.description)
                    }
                    // type 101 = link button not pressed; wait and retry
                    try await Task.sleep(nanoseconds: intervalNanos)
                }
            }
        }

        throw HueError.linkButtonNotPressed
    }
}