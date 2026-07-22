//
//  WLEDModels.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

// MARK: - State request (POST /json/state)

public struct WLEDStateRequest: Encodable, Sendable {
    public var on: Bool? = nil
    public var bri: Int? = nil           // 1–255
    public var transition: Int? = nil    // deciseconds
    public var seg: [Segment]? = nil

    public struct Segment: Encodable, Sendable {
        public let id: Int
        public let col: [[Int]]?         // [[r,g,b], ...]
        public let on: Bool?
        public let bri: Int?
    }

    public init() {}
}

// MARK: - State response (GET /json/state)

public struct WLEDStateResponse: Decodable, Sendable {
    public let on: Bool?
    public let bri: Int?
    public let transition: Int?
    public let seg: [Segment]?

    public struct Segment: Decodable, Sendable {
        public let id: Int?
        public let col: [[Int]]?
        public let on: Bool?
        public let bri: Int?
    }
}

// MARK: - Info response (GET /json/info)

public struct WLEDInfoResponse: Decodable, Sendable {
    public let name: String?
    public let mac: String?
    public let ver: String?
    public let leds: LEDs?

    public struct LEDs: Decodable, Sendable {
        public let count: Int?
    }
}