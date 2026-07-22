//
//  HueModels.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

// MARK: - Envelope

public struct HueResourceResponse<T: Decodable & Sendable>: Decodable, Sendable {
    public let errors: [HueResponseError]
    public let data: [T]
}

public struct HueResponseError: Decodable, Sendable {
    public let description: String
}

// MARK: - Light

public struct HueLight: Identifiable, Hashable, Decodable, Sendable {
    public let id: String
    public let metadata: Metadata?
    public let on: OnState?
    public let dimming: Dimming?
    public let color: ColorInfo?
    public let colorTemperature: ColorTemperature?

    public struct Metadata: Hashable, Decodable, Sendable {
        public let name: String?
        public let archetype: String?
    }

    public struct OnState: Hashable, Decodable, Sendable {
        public let on: Bool
    }

    public struct Dimming: Hashable, Decodable, Sendable {
        public let brightness: Double  // 0–100
    }

    public struct ColorInfo: Hashable, Decodable, Sendable {
        public let xy: XY?

        public struct XY: Hashable, Decodable, Sendable {
            public let x: Double
            public let y: Double
        }
    }

    public struct ColorTemperature: Hashable, Decodable, Sendable {
        public let mirek: Int?
    }

    enum CodingKeys: String, CodingKey {
        case id, metadata, on, dimming, color
        case colorTemperature = "color_temperature"
    }
}

// MARK: - PUT request body

public struct HueLightPutRequest: Encodable, Sendable {
    public var on: OnPayload? = nil
    public var dimming: DimmingPayload? = nil
    public var color: ColorPayload? = nil
    public var colorTemperature: ColorTemperaturePayload? = nil
    public var dynamics: DynamicsPayload? = nil

    public struct OnPayload: Encodable, Sendable { public let on: Bool }
    public struct DimmingPayload: Encodable, Sendable { public let brightness: Double }

    public struct ColorPayload: Encodable, Sendable {
        public let xy: XYPayload
        public struct XYPayload: Encodable, Sendable { public let x: Double; public let y: Double }
    }

    public struct ColorTemperaturePayload: Encodable, Sendable { public let mirek: Int }
    public struct DynamicsPayload: Encodable, Sendable { public let duration: Int }  // ms

    enum CodingKeys: String, CodingKey {
        case on, dimming, color, dynamics
        case colorTemperature = "color_temperature"
    }

    public init() {}
}

// MARK: - PUT response (CLIP v2 returns reference objects, not full light)

public struct HueResourceReference: Decodable, Sendable {
    public let rid: String
    public let rtype: String
}

// MARK: - Pairing

public struct HueRegisterRequest: Encodable, Sendable {
    public let devicetype: String
    public let generateclientkey: Bool
}

public struct HueRegisterResponseEntry: Decodable, Sendable {
    public let success: Success?
    public let error: RegisterError?

    public struct Success: Decodable, Sendable {
        public let username: String
        public let clientkey: String?
    }

    public struct RegisterError: Decodable, Sendable {
        public let type: Int
        public let description: String
    }
}

// MARK: - Cloud discovery

public struct HueDiscoveredBridgeDTO: Decodable, Sendable {
    public let id: String
    public let internalipaddress: String
    public let modelid: String?
}