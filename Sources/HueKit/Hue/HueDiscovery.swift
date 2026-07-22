//
//  HueDiscovery.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

public enum HueDiscovery {
    private static let cloudDiscoveryURL = URL(string: "https://discovery.meethue.com")!

    /// Queries Signify's cloud endpoint to locate bridges on the current network.
    public static func discoverViaCloud(session: URLSession = .shared) async throws -> [HueBridge] {
        let (data, response) = try await session.data(from: cloudDiscoveryURL)
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
        guard (200...299).contains(statusCode) else {
            throw HueError.server(status: statusCode, body: nil)
        }
        let dtos = try JSONDecoder().decode([HueDiscoveredBridgeDTO].self, from: data)
        return dtos.map { HueBridge(id: $0.id, ipAddress: $0.internalipaddress, modelId: $0.modelid) }
    }
}