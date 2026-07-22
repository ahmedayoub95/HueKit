//
//  UnifiedLightController.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

/// Aggregates multiple LightControllers and fans out calls concurrently.
public struct UnifiedApplyError: Error, Sendable {
    public struct Failure: Sendable {
        public let index: Int
        public let message: String
    }
    public let failures: [Failure]
}

public actor UnifiedLightController: LightController {
    private let controllers: [any LightController]

    public init(controllers: [any LightController]) {
        self.controllers = controllers
    }

    public func apply(_ state: LightState, to target: LightTarget) async throws {
        let controllers = self.controllers
        var failures: [UnifiedApplyError.Failure] = []

        await withTaskGroup(of: (Int, String?).self) { group in
            for (index, controller) in controllers.enumerated() {
                group.addTask {
                    do {
                        try await controller.apply(state, to: target)
                        return (index, nil)
                    } catch {
                        return (index, String(describing: error))
                    }
                }
            }
            for await (index, message) in group {
                if let message {
                    failures.append(.init(index: index, message: message))
                }
            }
        }

        if !failures.isEmpty {
            throw UnifiedApplyError(failures: failures)
        }
    }

    public func currentState(of target: LightTarget) async throws -> LightState {
        enum ReadOutcome {
            case success(LightState)
            case failure(String)
        }

        let controllers = self.controllers
        var outcomes: [(Int, ReadOutcome)] = []

        await withTaskGroup(of: (Int, LightState?, String?).self) { group in
            for (index, controller) in controllers.enumerated() {
                group.addTask {
                    do {
                        let state = try await controller.currentState(of: target)
                        return (index, state, nil)
                    } catch {
                        return (index, nil, String(describing: error))
                    }
                }
            }
            for await (index, state, message) in group {
                if let state {
                    outcomes.append((index, .success(state)))
                } else if let message {
                    outcomes.append((index, .failure(message)))
                }
            }
        }

        // Return first controller's state by index
        for (_, outcome) in outcomes.sorted(by: { $0.0 < $1.0 }) {
            if case .success(let state) = outcome { return state }
        }

        let failures = outcomes.compactMap { (index, outcome) -> UnifiedApplyError.Failure? in
            if case .failure(let msg) = outcome { return .init(index: index, message: msg) }
            return nil
        }
        throw UnifiedApplyError(failures: failures)
    }
}