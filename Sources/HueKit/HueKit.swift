//
//  HueKit.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

public enum HueKit {
    public static let version = "0.0.1-dev"
}

public struct HueBridge: Sendable, Hashable {
    public let id: String
    public let ipAddress: String
    public let modelId: String?
    public let name: String?

    public init(id: String, ipAddress: String, modelId: String? = nil, name: String? = nil) {
        self.id = id
        self.ipAddress = ipAddress
        self.modelId = modelId
        self.name = name
    }
}

public struct HueCredentials: Sendable, Codable {
    public let applicationKey: String
    public let clientKey: String?

    public init(applicationKey: String, clientKey: String? = nil) {
        self.applicationKey = applicationKey
        self.clientKey = clientKey
    }
}

public enum HueError: Error, Sendable {
    case bridgeNotFound
    case linkButtonNotPressed
    case unauthorized
    case unreachable(underlying: Error)
    case decoding(underlying: Error)
    case server(status: Int, body: String?)
    case unsupportedBridgeFirmware
}