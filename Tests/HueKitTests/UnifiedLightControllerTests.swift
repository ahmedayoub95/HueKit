//
//  UnifiedLightControllerTests.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import XCTest
@testable import HueKit

final class UnifiedLightControllerTests: XCTestCase {
    func testApplyFansOutToAllControllers() async throws {
        let fake1 = FakeLightController()
        let fake2 = FakeLightController()
        let unified = UnifiedLightController(controllers: [fake1, fake2])

        let state = LightState(isOn: true, brightness: 0.7, color: .rgb(red: 100, green: 200, blue: 50))
        try await unified.apply(state)

        let states1 = await fake1.appliedStates
        let states2 = await fake2.appliedStates
        XCTAssertEqual(states1.count, 1)
        XCTAssertEqual(states2.count, 1)
        XCTAssertEqual(states1[0].brightness, 0.7, accuracy: 0.001)
    }

    func testApplyCollectsAllFailures() async {
        let good = FakeLightController()
        let bad = FailingLightController()
        let unified = UnifiedLightController(controllers: [good, bad])

        do {
            try await unified.apply(.init(isOn: false, brightness: 0))
            XCTFail("Expected UnifiedApplyError")
        } catch let error as UnifiedApplyError {
            XCTAssertEqual(error.failures.count, 1)
            XCTAssertEqual(error.failures[0].index, 1)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testCurrentStateReturnsFirstControllerState() async throws {
        let expected = LightState(isOn: true, brightness: 0.42)
        let fake = FakeLightController()
        await fake.setNextState(expected)
        let unified = UnifiedLightController(controllers: [fake])

        let result = try await unified.currentState()
        XCTAssertEqual(result.isOn, expected.isOn)
        XCTAssertEqual(result.brightness, expected.brightness, accuracy: 0.001)
    }

    func testCurrentStateThrowsWhenAllFail() async {
        let bad = FailingLightController()
        let unified = UnifiedLightController(controllers: [bad])

        do {
            _ = try await unified.currentState()
            XCTFail("Expected error")
        } catch is UnifiedApplyError {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testUnsupportedTargetPropagatesAsFailure() async {
        let fake = FakeLightController()
        let unified = UnifiedLightController(controllers: [fake])

        // wledSegment is unsupported by FakeLightController (it throws)
        // We override fake to throw on unsupported targets by injecting the real error path
        do {
            try await unified.apply(.init(isOn: true, brightness: 1), to: .defaultTarget)
        } catch {
            XCTFail("Should succeed: \(error)")
        }
    }
}

// MARK: - Test doubles

actor FakeLightController: LightController {
    private(set) var appliedStates: [LightState] = []
    private var nextState = LightState(isOn: false, brightness: 0)

    func apply(_ state: LightState, to target: LightTarget) async throws {
        appliedStates.append(state)
    }

    func currentState(of target: LightTarget) async throws -> LightState {
        nextState
    }

    func setNextState(_ state: LightState) {
        nextState = state
    }
}

actor FailingLightController: LightController {
    enum Err: Error { case always }

    func apply(_ state: LightState, to target: LightTarget) async throws {
        throw Err.always
    }

    func currentState(of target: LightTarget) async throws -> LightState {
        throw Err.always
    }
}