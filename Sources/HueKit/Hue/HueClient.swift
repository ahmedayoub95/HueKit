//
//  HueClient.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

public actor HueClient: LightController {
    public nonisolated let bridge: HueBridge
    public nonisolated let credentials: HueCredentials
    private nonisolated let session: URLSession

    private var cachedLights: [HueLight] = []

    public init(bridge: HueBridge, credentials: HueCredentials, urlSession: URLSession? = nil) {
        self.bridge = bridge
        self.credentials = credentials
        self.session = urlSession ?? makeHueURLSession(bridgeHost: bridge.ipAddress, bridgeID: bridge.id)
    }

    // MARK: - Networking helpers

    private func baseURL() -> URL {
        URL(string: "https://\(bridge.ipAddress)/clip/v2/resource")!
    }

    /// GET — no request body.
    private func requestList<Response: Decodable & Sendable>(path: String) async throws -> [Response] {
        var request = URLRequest(url: baseURL().appendingPathComponent(path))
        request.httpMethod = "GET"
        request.setValue(credentials.applicationKey, forHTTPHeaderField: "hue-application-key")
        return try await performRequest(request)
    }

    /// PUT/POST — with Encodable body.
    private func requestList<Body: Encodable & Sendable, Response: Decodable & Sendable>(
        path: String,
        method: String = "PUT",
        body: Body
    ) async throws -> [Response] {
        var request = URLRequest(url: baseURL().appendingPathComponent(path))
        request.httpMethod = method
        request.setValue(credentials.applicationKey, forHTTPHeaderField: "hue-application-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        return try await performRequest(request)
    }

    private func performRequest<Response: Decodable & Sendable>(_ request: URLRequest) async throws -> [Response] {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw HueError.unreachable(underlying: error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw HueError.unreachable(underlying: URLError(.badServerResponse))
        }
        guard (200...299).contains(http.statusCode) else {
            throw HueError.server(status: http.statusCode, body: String(data: data, encoding: .utf8))
        }

        do {
            let envelope = try JSONDecoder().decode(HueResourceResponse<Response>.self, from: data)
            if let first = envelope.errors.first {
                throw HueError.server(status: -1, body: first.description)
            }
            return envelope.data
        } catch let error as HueError {
            throw error
        } catch {
            throw HueError.decoding(underlying: error)
        }
    }

    // MARK: - Public light API

    public func lights() async throws -> [HueLight] {
        let result: [HueLight] = try await requestList(path: "light")
        cachedLights = result
        return result
    }

    public func setLight(id: String, state: LightState) async throws {
        let _: [HueResourceReference] = try await requestList(
            path: "light/\(id)",
            method: "PUT",
            body: putRequest(for: state)
        )
    }

    private func putRequest(for state: LightState) -> HueLightPutRequest {
        var req = HueLightPutRequest()
        req.on = .init(on: state.isOn)
        req.dimming = .init(brightness: state.brightness * 100)

        if let color = state.color {
            if let xyVal = color.xy {
                req.color = .init(xy: .init(x: xyVal.x, y: xyVal.y))
            } else if case .mirek(let m) = color {
                req.colorTemperature = .init(mirek: m)
            }
        }

        if let duration = state.transitionDuration {
            req.dynamics = .init(duration: Int((duration * 1000).rounded()))
        }
        return req
    }

    // MARK: - LightController

    public func apply(_ state: LightState, to target: LightTarget) async throws {
        switch target {
        case .defaultTarget:
            if cachedLights.isEmpty { _ = try await lights() }
            for light in cachedLights {
                try await setLight(id: light.id, state: state)
            }
        case .hueLight(let id):
            try await setLight(id: id, state: state)
        case .wledSegment:
            throw LightControllerError.unsupportedTarget(target)
        }
    }

    public func currentState(of target: LightTarget) async throws -> LightState {
        switch target {
        case .defaultTarget:
            let list = try await lights()
            guard let first = list.first else { throw HueError.bridgeNotFound }
            return lightState(from: first)
        case .hueLight(let id):
            let list: [HueLight] = try await requestList(path: "light/\(id)")
            guard let light = list.first else { throw HueError.bridgeNotFound }
            return lightState(from: light)
        case .wledSegment:
            throw LightControllerError.unsupportedTarget(target)
        }
    }

    private func lightState(from light: HueLight) -> LightState {
        var color: LightColor?
        if let xy = light.color?.xy {
            color = .xy(x: xy.x, y: xy.y)
        } else if let mirek = light.colorTemperature?.mirek {
            color = .mirek(mirek)
        }
        return LightState(
            isOn: light.on?.on ?? false,
            brightness: (light.dimming?.brightness ?? 100.0) / 100.0,
            color: color
        )
    }

    // MARK: - SSE event stream

    public nonisolated func eventStream() -> AsyncThrowingStream<Data, Error> {
        let ipAddress = bridge.ipAddress
        let appKey = credentials.applicationKey
        let session = self.session

        return AsyncThrowingStream { continuation in
            Task {
                var request = URLRequest(url: URL(string: "https://\(ipAddress)/eventstream/clip/v2")!)
                request.setValue(appKey, forHTTPHeaderField: "hue-application-key")
                request.setValue("text/event-stream", forHTTPHeaderField: "Accept")

                do {
                    let (bytes, response) = try await session.bytes(for: request)
                    let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
                    guard (200...299).contains(statusCode) else {
                        continuation.finish(throwing: HueError.server(status: statusCode, body: nil))
                        return
                    }
                    for try await line in bytes.lines {
                        guard line.hasPrefix("data: ") else { continue }
                        let json = String(line.dropFirst(6))
                        if let data = json.data(using: .utf8) { continuation.yield(data) }
                    }
                    continuation.finish()
                } catch let error as HueError {
                    continuation.finish(throwing: error)
                } catch {
                    continuation.finish(throwing: HueError.unreachable(underlying: error))
                }
            }
        }
    }
}