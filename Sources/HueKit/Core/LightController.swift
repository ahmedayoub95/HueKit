//
//  LightController.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

public enum LightTarget: Sendable, Hashable {
    case defaultTarget
    case hueLight(id: String)
    case wledSegment(id: Int)
}

public enum LightControllerError: Error, Sendable {
    case unsupportedTarget(LightTarget)
}

public protocol LightController: Sendable {
    func apply(_ state: LightState, to target: LightTarget) async throws
    func currentState(of target: LightTarget) async throws -> LightState
}

public extension LightController {
    func apply(_ state: LightState) async throws {
        try await apply(state, to: .defaultTarget)
    }

    func currentState() async throws -> LightState {
        try await currentState(of: .defaultTarget)
    }
}