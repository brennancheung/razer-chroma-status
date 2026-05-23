import Foundation

/// A named color/brightness preset for the dock.
public struct Preset: Sendable {
    public let name: String
    public let color: String
    public let brightnessPercent: UInt
    public let description: String

    public init(name: String, color: String, brightnessPercent: UInt, description: String) {
        self.name = name
        self.color = color
        self.brightnessPercent = brightnessPercent
        self.description = description
    }

    /// Parsed red component from the hex color string.
    public var r: UInt8 {
        let rgb = parseColor(color)
        return rgb?.r ?? 0
    }

    /// Parsed green component from the hex color string.
    public var g: UInt8 {
        let rgb = parseColor(color)
        return rgb?.g ?? 0
    }

    /// Parsed blue component from the hex color string.
    public var b: UInt8 {
        let rgb = parseColor(color)
        return rgb?.b ?? 0
    }

    /// Brightness as a raw 0-255 value converted from the percent.
    public var brightnessValue: UInt8 {
        return UInt8((brightnessPercent * 255 + 50) / 100)
    }
}

/// Built-in status-light preset definitions.
public enum Presets {
    public static let all: [Preset] = [
        Preset(name: "on",        color: "#300070", brightnessPercent: 20, description: "dim deep royal purple"),
        Preset(name: "idle",      color: "#22004f", brightnessPercent: 12, description: "very dim purple"),
        Preset(name: "running",   color: "#0048ff", brightnessPercent: 28, description: "blue, work in progress"),
        Preset(name: "busy",      color: "#00a0ff", brightnessPercent: 28, description: "cyan-blue, active/busy"),
        Preset(name: "success",   color: "#00aa44", brightnessPercent: 30, description: "green, success"),
        Preset(name: "failure",   color: "#cc0033", brightnessPercent: 35, description: "red, failure"),
        Preset(name: "warning",   color: "#ff8c00", brightnessPercent: 30, description: "amber, warning"),
        Preset(name: "recording", color: "#ff0022", brightnessPercent: 25, description: "red, microphone/recording"),
        Preset(name: "meeting",   color: "#9a4dff", brightnessPercent: 25, description: "purple, meeting/focus"),
    ]

    /// Find a preset by name (case-sensitive).
    public static func find(name: String) -> Preset? {
        return all.first { $0.name == name }
    }
}

/// Parse a hex color string (#RRGGBB or RRGGBB) into RGB components.
public func parseColor(_ input: String) -> (r: UInt8, g: UInt8, b: UInt8)? {
    var hex = input
    if hex.hasPrefix("#") {
        hex = String(hex.dropFirst())
    }
    guard hex.count == 6 else { return nil }
    guard hex.allSatisfy({ $0.isHexDigit }) else { return nil }

    let rStr = String(hex.prefix(2))
    let gStr = String(hex.dropFirst(2).prefix(2))
    let bStr = String(hex.dropFirst(4).prefix(2))

    guard let r = UInt8(rStr, radix: 16),
          let g = UInt8(gStr, radix: 16),
          let b = UInt8(bStr, radix: 16) else {
        return nil
    }
    return (r, g, b)
}

/// Parse a brightness value. 0-100 is treated as percent (converted to 0-255).
/// Values above 100 are treated as raw 0-255 values.
public func parseBrightness(_ input: String) -> UInt8? {
    guard let value = Int(input), value >= 0, value <= 255 else { return nil }
    if value <= 100 {
        return UInt8((value * 255 + 50) / 100)
    }
    return UInt8(value)
}

/// Convert a raw 0-255 brightness value to a 0-100 percent value.
public func brightnessPercent(_ value: UInt8) -> UInt {
    return UInt((UInt(value) * 100 + 127) / 255)
}
