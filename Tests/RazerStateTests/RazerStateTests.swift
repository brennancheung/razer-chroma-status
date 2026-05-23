import XCTest
@testable import RazerState

final class RazerStateTests: XCTestCase {

    // MARK: - DeviceState defaults

    func testDeviceStateDefaultMode() {
        let state = DeviceState()
        XCTAssertEqual(state.mode, "off")
    }

    func testDeviceStateDefaultName() {
        let state = DeviceState()
        XCTAssertEqual(state.name, "off")
    }

    func testDeviceStateDefaultColor() {
        let state = DeviceState()
        XCTAssertEqual(state.color, "#000000")
    }

    func testDeviceStateDefaultBrightness() {
        let state = DeviceState()
        XCTAssertEqual(state.brightness, 0)
    }

    func testDeviceStateDefaultBrightnessPercent() {
        let state = DeviceState()
        XCTAssertEqual(state.brightnessPercent, 0)
    }

    func testDeviceStateDefaultDevice() {
        let state = DeviceState()
        XCTAssertEqual(state.device, "Razer Thunderbolt 4 Dock Chroma")
    }

    func testDeviceStateDefaultVid() {
        let state = DeviceState()
        XCTAssertEqual(state.vid, "1532")
    }

    func testDeviceStateDefaultPid() {
        let state = DeviceState()
        XCTAssertEqual(state.pid, "0F21")
    }

    // MARK: - DeviceState with custom values

    func testDeviceStateCustomValues() {
        let state = DeviceState(
            mode: "static",
            name: "running",
            color: "#0048ff",
            brightness: 71,
            brightnessPercent: 28,
            device: "Custom Device",
            vid: "AAAA",
            pid: "BBBB"
        )
        XCTAssertEqual(state.mode, "static")
        XCTAssertEqual(state.name, "running")
        XCTAssertEqual(state.color, "#0048ff")
        XCTAssertEqual(state.brightness, 71)
        XCTAssertEqual(state.brightnessPercent, 28)
        XCTAssertEqual(state.device, "Custom Device")
        XCTAssertEqual(state.vid, "AAAA")
        XCTAssertEqual(state.pid, "BBBB")
    }

    // MARK: - Codable round-trip

    func testCodableRoundTrip() throws {
        let original = DeviceState(
            mode: "static",
            name: "success",
            color: "#00aa44",
            brightness: 77,
            brightnessPercent: 30
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(original)
        let decoded = try JSONDecoder().decode(DeviceState.self, from: data)

        XCTAssertEqual(decoded.mode, original.mode)
        XCTAssertEqual(decoded.name, original.name)
        XCTAssertEqual(decoded.color, original.color)
        XCTAssertEqual(decoded.brightness, original.brightness)
        XCTAssertEqual(decoded.brightnessPercent, original.brightnessPercent)
        XCTAssertEqual(decoded.device, original.device)
        XCTAssertEqual(decoded.vid, original.vid)
        XCTAssertEqual(decoded.pid, original.pid)
    }

    func testCodableRoundTripDefaultState() throws {
        let original = DeviceState()
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(DeviceState.self, from: data)

        XCTAssertEqual(decoded.mode, "off")
        XCTAssertEqual(decoded.name, "off")
        XCTAssertEqual(decoded.color, "#000000")
        XCTAssertEqual(decoded.brightness, 0)
        XCTAssertEqual(decoded.brightnessPercent, 0)
        XCTAssertEqual(decoded.device, "Razer Thunderbolt 4 Dock Chroma")
        XCTAssertEqual(decoded.vid, "1532")
        XCTAssertEqual(decoded.pid, "0F21")
    }

    // MARK: - JSON uses snake_case keys

    func testJSONUsesSnakeCaseKeys() throws {
        let state = DeviceState(
            mode: "static",
            name: "warning",
            color: "#ff8c00",
            brightness: 77,
            brightnessPercent: 30
        )
        let data = try JSONEncoder().encode(state)
        let jsonString = String(data: data, encoding: .utf8)!

        // Must use snake_case key
        XCTAssertTrue(jsonString.contains("\"brightness_percent\""), "JSON should use 'brightness_percent' (snake_case)")
        // Must NOT use camelCase key
        XCTAssertFalse(jsonString.contains("\"brightnessPercent\""), "JSON should NOT use 'brightnessPercent' (camelCase)")
    }

    func testJSONContainsAllExpectedKeys() throws {
        let state = DeviceState()
        let data = try JSONEncoder().encode(state)
        let jsonString = String(data: data, encoding: .utf8)!

        let expectedKeys = ["mode", "name", "color", "brightness", "brightness_percent", "device", "vid", "pid"]
        for key in expectedKeys {
            XCTAssertTrue(jsonString.contains("\"\(key)\""), "JSON should contain key '\(key)'")
        }
    }

    // MARK: - JSON format matches the stable state file schema

    func testJSONOutputMatchesStableSchema() throws {
        // The stable schema stores: mode, name, color (#RRGGBB uppercase), brightness (raw), brightness_percent, device, vid, pid
        let state = DeviceState(
            mode: "static",
            name: "running",
            color: "#0048FF",
            brightness: 71,
            brightnessPercent: 28,
            device: "Razer Thunderbolt 4 Dock Chroma",
            vid: "1532",
            pid: "0F21"
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(state)
        let decoded = try JSONDecoder().decode(DeviceState.self, from: data)

        // Verify all fields survive the round trip
        XCTAssertEqual(decoded.mode, "static")
        XCTAssertEqual(decoded.name, "running")
        XCTAssertEqual(decoded.color, "#0048FF")
        XCTAssertEqual(decoded.brightness, 71)
        XCTAssertEqual(decoded.brightnessPercent, 28)
        XCTAssertEqual(decoded.device, "Razer Thunderbolt 4 Dock Chroma")
        XCTAssertEqual(decoded.vid, "1532")
        XCTAssertEqual(decoded.pid, "0F21")
    }

    func testJSONCanDecodeStableStateFormat() throws {
        // Simulate the stable JSON state file format
        let cJson = """
        {
          "mode": "static",
          "name": "on",
          "color": "#300070",
          "brightness": 51,
          "brightness_percent": 20,
          "device": "Razer Thunderbolt 4 Dock Chroma",
          "vid": "1532",
          "pid": "0F21"
        }
        """
        let data = cJson.data(using: .utf8)!
        let state = try JSONDecoder().decode(DeviceState.self, from: data)

        XCTAssertEqual(state.mode, "static")
        XCTAssertEqual(state.name, "on")
        XCTAssertEqual(state.color, "#300070")
        XCTAssertEqual(state.brightness, 51)
        XCTAssertEqual(state.brightnessPercent, 20)
        XCTAssertEqual(state.device, "Razer Thunderbolt 4 Dock Chroma")
        XCTAssertEqual(state.vid, "1532")
        XCTAssertEqual(state.pid, "0F21")
    }

    func testJSONCanDecodeOffState() throws {
        // Stable JSON representation for "off"
        let cJson = """
        {
          "mode": "off",
          "name": "off",
          "color": "#000000",
          "brightness": 0,
          "brightness_percent": 0,
          "device": "Razer Thunderbolt 4 Dock Chroma",
          "vid": "1532",
          "pid": "0F21"
        }
        """
        let data = cJson.data(using: .utf8)!
        let state = try JSONDecoder().decode(DeviceState.self, from: data)

        XCTAssertEqual(state.mode, "off")
        XCTAssertEqual(state.name, "off")
        XCTAssertEqual(state.color, "#000000")
        XCTAssertEqual(state.brightness, 0)
        XCTAssertEqual(state.brightnessPercent, 0)
    }

    // MARK: - StateManager: read from nonexistent directory

    func testReadFromNonexistentDirectoryReturnsNil() {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let manager = StateManager(configDir: tmpDir)
        XCTAssertNil(manager.read())
    }

    func testReadFromEmptyDirectoryReturnsNil() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let manager = StateManager(configDir: tmpDir)
        XCTAssertNil(manager.read())
    }

    // MARK: - StateManager: write creates directory

    func testWriteCreatesDirectoryIfNeeded() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let manager = StateManager(configDir: tmpDir)

        // Directory should not exist yet
        XCTAssertFalse(FileManager.default.fileExists(atPath: tmpDir.path))

        let state = DeviceState()
        try manager.write(state)

        // Directory should now exist
        var isDir: ObjCBool = false
        XCTAssertTrue(FileManager.default.fileExists(atPath: tmpDir.path, isDirectory: &isDir))
        XCTAssertTrue(isDir.boolValue)

        // File should exist
        XCTAssertTrue(FileManager.default.fileExists(atPath: manager.statePath.path))
    }

    func testWriteCreatesNestedDirectoryIfNeeded() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
            .appendingPathComponent("nested", isDirectory: true)
            .appendingPathComponent("deeply", isDirectory: true)
        defer {
            // Clean up parent
            let parent = tmpDir.deletingLastPathComponent().deletingLastPathComponent()
            try? FileManager.default.removeItem(at: parent)
        }

        let manager = StateManager(configDir: tmpDir)
        try manager.write(DeviceState())

        XCTAssertNotNil(manager.read())
    }

    // MARK: - StateManager: write then read round-trips

    func testWriteThenReadRoundTrips() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let manager = StateManager(configDir: tmpDir)
        let original = DeviceState(
            mode: "static",
            name: "running",
            color: "#0048ff",
            brightness: 71,
            brightnessPercent: 28
        )
        try manager.write(original)
        let loaded = manager.read()

        XCTAssertNotNil(loaded)
        XCTAssertEqual(loaded?.mode, "static")
        XCTAssertEqual(loaded?.name, "running")
        XCTAssertEqual(loaded?.color, "#0048ff")
        XCTAssertEqual(loaded?.brightness, 71)
        XCTAssertEqual(loaded?.brightnessPercent, 28)
        XCTAssertEqual(loaded?.device, "Razer Thunderbolt 4 Dock Chroma")
        XCTAssertEqual(loaded?.vid, "1532")
        XCTAssertEqual(loaded?.pid, "0F21")
    }

    func testWriteThenReadPreservesAllFields() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let manager = StateManager(configDir: tmpDir)
        let original = DeviceState(
            mode: "static",
            name: "failure",
            color: "#cc0033",
            brightness: 89,
            brightnessPercent: 35,
            device: "Custom Device",
            vid: "DEAD",
            pid: "BEEF"
        )
        try manager.write(original)
        let loaded = manager.read()!

        XCTAssertEqual(loaded.mode, original.mode)
        XCTAssertEqual(loaded.name, original.name)
        XCTAssertEqual(loaded.color, original.color)
        XCTAssertEqual(loaded.brightness, original.brightness)
        XCTAssertEqual(loaded.brightnessPercent, original.brightnessPercent)
        XCTAssertEqual(loaded.device, original.device)
        XCTAssertEqual(loaded.vid, original.vid)
        XCTAssertEqual(loaded.pid, original.pid)
    }

    // MARK: - StateManager: multiple writes (last write wins)

    func testMultipleWritesLastWriteWins() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let manager = StateManager(configDir: tmpDir)

        // Write first state
        let first = DeviceState(
            mode: "static",
            name: "running",
            color: "#0048ff",
            brightness: 71,
            brightnessPercent: 28
        )
        try manager.write(first)

        // Write second state
        let second = DeviceState(
            mode: "static",
            name: "success",
            color: "#00aa44",
            brightness: 77,
            brightnessPercent: 30
        )
        try manager.write(second)

        // Read should return the second state
        let loaded = manager.read()!
        XCTAssertEqual(loaded.name, "success")
        XCTAssertEqual(loaded.color, "#00aa44")
        XCTAssertEqual(loaded.brightness, 77)
        XCTAssertEqual(loaded.brightnessPercent, 30)
    }

    func testWriteOffOverwritesPreviousState() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let manager = StateManager(configDir: tmpDir)

        // Write running state
        try manager.write(DeviceState(
            mode: "static",
            name: "running",
            color: "#0048ff",
            brightness: 71,
            brightnessPercent: 28
        ))

        // Write off state
        try manager.write(DeviceState())

        let loaded = manager.read()!
        XCTAssertEqual(loaded.mode, "off")
        XCTAssertEqual(loaded.name, "off")
        XCTAssertEqual(loaded.color, "#000000")
        XCTAssertEqual(loaded.brightness, 0)
        XCTAssertEqual(loaded.brightnessPercent, 0)
    }

    // MARK: - StateManager: statePath

    func testStatePathIsInConfigDir() {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("test-config", isDirectory: true)
        let manager = StateManager(configDir: tmpDir)
        XCTAssertEqual(manager.statePath.lastPathComponent, "state.json")
        XCTAssertTrue(manager.statePath.path.contains("test-config"))
    }

    // MARK: - StateManager: JSON file format on disk

    func testWrittenFileContainsSnakeCaseKeys() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let manager = StateManager(configDir: tmpDir)
        try manager.write(DeviceState(
            mode: "static",
            name: "on",
            color: "#300070",
            brightness: 51,
            brightnessPercent: 20
        ))

        let data = try Data(contentsOf: manager.statePath)
        let jsonString = String(data: data, encoding: .utf8)!

        XCTAssertTrue(jsonString.contains("\"brightness_percent\""))
        XCTAssertFalse(jsonString.contains("\"brightnessPercent\""))
    }

    func testWrittenFileIsPrettyPrinted() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let manager = StateManager(configDir: tmpDir)
        try manager.write(DeviceState())

        let data = try Data(contentsOf: manager.statePath)
        let jsonString = String(data: data, encoding: .utf8)!

        // Pretty-printed JSON should contain newlines and indentation
        XCTAssertTrue(jsonString.contains("\n"), "Written JSON should be pretty-printed with newlines")
    }
}
