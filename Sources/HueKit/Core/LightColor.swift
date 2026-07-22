//
//  LightColor.swift
//  HueKit
//
//  Created by Ahmed Ayub on 27/06/2026.
//

import Foundation

public enum LightColor: Sendable, Hashable {
    case xy(x: Double, y: Double)
    case rgb(red: UInt8, green: UInt8, blue: UInt8)
    case mirek(Int)

    public static func kelvin(_ kelvin: Int) -> LightColor {
        .mirek(Int((1_000_000.0 / Double(kelvin)).rounded()))
    }

    /// Returns xy chromaticity, converting from RGB if needed. nil for .mirek.
    public var xy: (x: Double, y: Double)? {
        switch self {
        case .xy(let x, let y): return (x, y)
        case .rgb(let r, let g, let b): return Self.rgbToXY(red: r, green: g, blue: b)
        case .mirek: return nil
        }
    }

    /// Returns RGB, converting from xy if needed. nil for .mirek.
    public var rgb: (red: UInt8, green: UInt8, blue: UInt8)? {
        switch self {
        case .rgb(let r, let g, let b): return (r, g, b)
        case .xy(let x, let y): return Self.xyToRGB(x: x, y: y)
        case .mirek: return nil
        }
    }

    // MARK: - Colour math (Wide gamut D65 / Philips Hue SDK coefficients)

    static func rgbToXY(red: UInt8, green: UInt8, blue: UInt8) -> (x: Double, y: Double) {
        func gamma(_ c: Double) -> Double {
            c > 0.04045 ? pow((c + 0.055) / 1.055, 2.4) : c / 12.92
        }
        let r = gamma(Double(red) / 255.0)
        let g = gamma(Double(green) / 255.0)
        let b = gamma(Double(blue) / 255.0)

        let X = r * 0.664511 + g * 0.154324 + b * 0.162028
        let Y = r * 0.283881 + g * 0.668433 + b * 0.047685
        let Z = r * 0.000088 + g * 0.072310 + b * 0.986039

        let sum = X + Y + Z
        guard sum > 0 else { return (x: 0.3227, y: 0.3290) }
        return (x: X / sum, y: Y / sum)
    }

    static func xyToRGB(x: Double, y: Double) -> (red: UInt8, green: UInt8, blue: UInt8) {
        guard y > 0 else { return (0, 0, 0) }
        let z = 1.0 - x - y
        let Y = 1.0
        let X = (Y / y) * x
        let Z = (Y / y) * z

        var r =  X * 1.656492 - Y * 0.354851 - Z * 0.255038
        var g = -X * 0.707196 + Y * 1.655397 + Z * 0.036152
        var b =  X * 0.051713 - Y * 0.121364 + Z * 1.011530

        let maxVal = max(r, g, b, 0.0001)
        r /= maxVal; g /= maxVal; b /= maxVal

        func gammaEncode(_ c: Double) -> Double {
            c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1.0 / 2.4) - 0.055
        }
        let rOut = gammaEncode(max(0, r))
        let gOut = gammaEncode(max(0, g))
        let bOut = gammaEncode(max(0, b))

        return (
            red: UInt8(clamping: Int((rOut * 255).rounded())),
            green: UInt8(clamping: Int((gOut * 255).rounded())),
            blue: UInt8(clamping: Int((bOut * 255).rounded()))
        )
    }
}