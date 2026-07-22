//
//  WLEDClient.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

public enum WLEDError: Error, Sendable {
    case invalidResponse
    case unsupportedColorRepresentation
    case unreachable(underlying: Error)
    case server(status: Int, body: String?)
}

public actor WLEDClient: LightController {
    public nonisolated let device: WLEDDevice
    private nonisolated let session: URLSession

    public init(device: WLEDDevice, urlSession: URLSession = .shared) {
        self.device = device
        self.session = urlSession
    }

    private func baseURL() -> URL {
        URL(string: "http://\(device.ipAddress)")!
    }

    // MARK: - Public API

    public func info() async throws -> WLEDInfoResponse {
        let (data, response) = try await get(path: "json/info")
        try validateHTTP(response, data: data)
        return try decode(data)
    }

    public func getState() async throws -> WLEDStateResponse {
        let (data, response) = try await get(path: "json/state")
        try validateHTTP(response, data: data)
        return try decode(data)
    }

    public func setState(_ req: WLEDStateRequest) async throws {
        let (data, response) = try await post(path: "json/state", body: req)
        try validateHTTP(response, data: data)
    }

    // MARK: - LightController

    public func apply(_ state: LightState, to target: LightTarget) async throws {
        switch target {
        case .hueLight:
            throw LightControllerError.unsupportedTarget(target)

        case .defaultTarget:
            var req = WLEDStateRequest()
            req.on = state.isOn
            req.bri = briValue(from: state.brightness)
            req.transition = transitionValue(from: state.transitionDuration)
            if let color = state.color {
                let cols = try rgbArray(from: color)
                req.seg = [.init(id: 0, col: cols, on: nil, bri: nil)]
            }
            try await setState(req)

        case .wledSegment(let segID):
            var req = WLEDStateRequest()
            req.transition = transitionValue(from: state.transitionDuration)
            let bri = briValue(from: state.brightness)
            var cols: [[Int]]?
            if let color = state.color {
                cols = try rgbArray(from: color)
            }
            req.seg = [.init(id: segID, col: cols, on: state.isOn, bri: bri)]
            try await setState(req)
        }
    }

    public func currentState(of target: LightTarget) async throws -> LightState {
        switch target {
        case .hueLight:
            throw LightControllerError.unsupportedTarget(target)
        case .defaultTarget, .wledSegment:
            break
        }

        let wledState = try await getState()
        let isOn = wledState.on ?? false
        let brightness = Double(wledState.bri ?? 255) / 255.0

        var color: LightColor?
        let targetSeg: WLEDStateResponse.Segment?
        if case .wledSegment(let segID) = target {
            targetSeg = wledState.seg?.first(where: { $0.id == segID })
        } else {
            targetSeg = wledState.seg?.first
        }
        if let col = targetSeg?.col?.first, col.count >= 3 {
            color = .rgb(
                red: UInt8(clamping: col[0]),
                green: UInt8(clamping: col[1]),
                blue: UInt8(clamping: col[2])
            )
        }

        return LightState(isOn: isOn, brightness: brightness, color: color)
    }

    // MARK: - Helpers

    private func get(path: String) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(from: baseURL().appendingPathComponent(path))
        } catch {
            throw WLEDError.unreachable(underlying: error)
        }
    }

    private func post<Body: Encodable>(path: String, body: Body) async throws -> (Data, URLResponse) {
        var request = URLRequest(url: baseURL().appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        do {
            return try await session.data(for: request)
        } catch {
            throw WLEDError.unreachable(underlying: error)
        }
    }

    private func validateHTTP(_ response: URLResponse, data: Data) throws {
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
        guard (200...299).contains(statusCode) else {
            throw WLEDError.server(status: statusCode, body: String(data: data, encoding: .utf8))
        }
    }

    private func decode<T: Decodable>(_ data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw WLEDError.invalidResponse
        }
    }

    private func briValue(from brightness: Double) -> Int {
        max(1, min(255, Int((brightness * 255).rounded())))
    }

    private func transitionValue(from duration: TimeInterval?) -> Int? {
        duration.map { Int(($0 * 10).rounded()) }
    }

    private func rgbArray(from color: LightColor) throws -> [[Int]] {
        switch color {
        case .rgb(let r, let g, let b):
            return [[Int(r), Int(g), Int(b)]]
        case .xy(let x, let y):
            let rgb = LightColor.xyToRGB(x: x, y: y)
            return [[Int(rgb.red), Int(rgb.green), Int(rgb.blue)]]
        case .mirek:
            throw WLEDError.unsupportedColorRepresentation
        }
    }
}