//
//  LightState.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

public struct LightState: Sendable, Hashable {
    public var isOn: Bool
    /// Normalised brightness 0.0 – 1.0.
    public var brightness: Double
    public var color: LightColor?
    public var transitionDuration: TimeInterval?

    public init(
        isOn: Bool,
        brightness: Double,
        color: LightColor? = nil,
        transitionDuration: TimeInterval? = nil
    ) {
        self.isOn = isOn
        self.brightness = min(1.0, max(0.0, brightness))
        self.color = color
        self.transitionDuration = transitionDuration
    }
}