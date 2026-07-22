//
//  WLEDDevice.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

public struct WLEDDevice: Sendable, Hashable {
    public let ipAddress: String
    public let id: String?
    public let name: String?

    public init(ipAddress: String, id: String? = nil, name: String? = nil) {
        self.ipAddress = ipAddress
        self.id = id
        self.name = name
    }
}