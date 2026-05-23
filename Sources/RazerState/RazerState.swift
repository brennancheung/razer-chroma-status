import Foundation

/// Represents the last-applied device state, persisted as JSON.
public struct DeviceState: Codable, Sendable {
    public var mode: String
    public var name: String
    public var color: String
    public var brightness: UInt8
    public var brightnessPercent: UInt
    public var device: String
    public var vid: String
    public var pid: String

    public init(
        mode: String = "off",
        name: String = "off",
        color: String = "#000000",
        brightness: UInt8 = 0,
        brightnessPercent: UInt = 0,
        device: String = "Razer Thunderbolt 4 Dock Chroma",
        vid: String = "1532",
        pid: String = "0F21"
    ) {
        self.mode = mode
        self.name = name
        self.color = color
        self.brightness = brightness
        self.brightnessPercent = brightnessPercent
        self.device = device
        self.vid = vid
        self.pid = pid
    }

    enum CodingKeys: String, CodingKey {
        case mode
        case name
        case color
        case brightness
        case brightnessPercent = "brightness_percent"
        case device
        case vid
        case pid
    }
}

/// Manages reading and writing the device state JSON file.
public struct StateManager: Sendable {
    public let configDir: URL

    /// Initialize with an optional config directory. Defaults to ~/.config/razer-chroma-status/.
    public init(configDir: URL? = nil) {
        if let dir = configDir {
            self.configDir = dir
        } else {
            let home = FileManager.default.homeDirectoryForCurrentUser
            self.configDir = home
                .appendingPathComponent(".config", isDirectory: true)
                .appendingPathComponent("razer-chroma-status", isDirectory: true)
        }
    }

    /// The path to the state.json file.
    public var statePath: URL {
        return configDir.appendingPathComponent("state.json")
    }

    /// Read the current device state from disk.
    public func read() -> DeviceState? {
        guard let data = try? Data(contentsOf: statePath) else { return nil }
        let decoder = JSONDecoder()
        return try? decoder.decode(DeviceState.self, from: data)
    }

    /// Write the device state to disk, creating the config directory if needed.
    public func write(_ state: DeviceState) throws {
        try FileManager.default.createDirectory(at: configDir, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(state)
        try data.write(to: statePath, options: .atomic)
    }
}
