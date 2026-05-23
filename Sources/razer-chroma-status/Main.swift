import ArgumentParser
import Foundation
import RazerPresets
import RazerProtocol
import RazerState
import RazerUSB

// MARK: - Helpers

/// Format a 90-byte report as space-separated hex.
func formatHexReport(_ report: RazerReport) -> String {
    let bytes = report.serialized()
    return bytes.map { String(format: "%02x", $0) }.joined(separator: " ")
}

/// Print a message to stderr.
func printError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

/// Open the Razer dock device, or print an error and throw exit code 2.
func openDevice() throws -> RazerUSBDevice {
    guard let device = RazerUSBDevice.find(
        vendorId: RazerConstants.vendorId,
        productId: RazerConstants.dockChromaPid
    ) else {
        printError(
            "Could not open Razer Thunderbolt 4 Dock Chroma (1532:0F21). Try sudo, or quit apps using it."
        )
        throw ExitCode(2)
    }
    return device
}

/// Send a report to the device, validate response, and return it.
/// Throws on transfer failure or response mismatch.
func sendAndValidate(
    device: RazerUSBDevice, report: RazerReport, label: String
) throws {
    let response = try device.sendReport(report)
    if response.commandClass != report.commandClass
        || response.commandId != report.commandId
    {
        printError(
            "\(label) response mismatch: status=\(String(format: "%02x", response.status)) "
                + "class=\(String(format: "%02x", response.commandClass)) "
                + "cmd=\(String(format: "%02x", response.commandId))"
        )
        throw ExitCode(1)
    }
    if response.status != 0x02 && response.status != 0x01 {
        printError(
            "\(label) returned status 0x\(String(format: "%02x", response.status))"
        )
        throw ExitCode(1)
    }
}

/// Format a color as uppercase #RRGGBB.
func formatColor(r: UInt8, g: UInt8, b: UInt8) -> String {
    return String(format: "#%02X%02X%02X", r, g, b)
}

// MARK: - Root Command

@main
struct RazerChromaStatus: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "razer-chroma-status",
        abstract:
            "Tiny status-light controller for Razer Thunderbolt 4 Dock Chroma",
        subcommands: [
            Set.self,
            Mark.self,
            Breathe.self,
            Off.self,
            Brightness.self,
            ListDevices.self,
            Status.self,
            PresetsCmd.self,
            Serve.self,
        ]
    )
}

// MARK: - set

struct Set: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Set a static color on the dock"
    )

    @Argument(help: "Color in #RRGGBB format")
    var color: String

    @Option(help: "Brightness as 0-100 percent")
    var brightness: Int = 20

    @Flag(help: "Output JSON")
    var json: Bool = false

    @Flag(help: "Print reports without sending")
    var dryRun: Bool = false

    func run() throws {
        guard let rgb = parseColor(color) else {
            printError("Invalid color '\(color)'. Use #RRGGBB.")
            throw ExitCode(64)
        }

        guard let brightnessRaw = parseBrightness(String(brightness)) else {
            printError(
                "Invalid brightness. Use 0-100 percent or 0-255."
            )
            throw ExitCode(64)
        }

        let brightnessReport = RazerCommand.brightness(brightnessRaw)
        let colorReport = RazerCommand.staticColor(
            r: rgb.r, g: rgb.g, b: rgb.b)

        if dryRun {
            print("brightness report: \(formatHexReport(brightnessReport))")
            print("static report: \(formatHexReport(colorReport))")
            if json {
                let pct = brightnessPercent(brightnessRaw)
                let colorStr = formatColor(r: rgb.r, g: rgb.g, b: rgb.b)
                print(
                    "{\"ok\":true,\"mode\":\"static\",\"name\":\"custom\","
                        + "\"color\":\"\(colorStr)\","
                        + "\"brightness\":\(brightnessRaw),"
                        + "\"brightness_percent\":\(pct)}"
                )
            }
            return
        }

        let device = try openDevice()
        defer { device.close() }

        try sendAndValidate(
            device: device, report: brightnessReport, label: "brightness")
        try sendAndValidate(
            device: device, report: colorReport, label: "static")

        let pct = brightnessPercent(brightnessRaw)
        let colorStr = formatColor(r: rgb.r, g: rgb.g, b: rgb.b)

        let stateManager = StateManager()
        let state = DeviceState(
            mode: "static",
            name: "custom",
            color: colorStr,
            brightness: brightnessRaw,
            brightnessPercent: pct
        )
        try stateManager.write(state)

        if json {
            print(
                "{\"ok\":true,\"mode\":\"static\",\"name\":\"custom\","
                    + "\"color\":\"\(colorStr)\","
                    + "\"brightness\":\(brightnessRaw),"
                    + "\"brightness_percent\":\(pct)}"
            )
        } else {
            print(
                "Set Razer dock to custom: \(colorStr) at \(brightnessRaw)/255 (\(pct)%)."
            )
        }
    }
}

// MARK: - mark

struct Mark: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Apply a named preset",
        discussion: """
            Available presets:
            \(Presets.all.map { p in
                String(format: "  %-10s %-8s %3u%%  %s", (p.name as NSString).utf8String!, (p.color as NSString).utf8String!, p.brightnessPercent, (p.description as NSString).utf8String!)
            }.joined(separator: "\n"))
            """
    )

    @Argument(help: "Preset name (\(Presets.all.map(\.name).joined(separator: ", ")))")
    var name: String

    @Flag(help: "Output JSON")
    var json: Bool = false

    @Flag(help: "Print reports without sending")
    var dryRun: Bool = false

    func run() throws {
        guard let preset = Presets.find(name: name) else {
            printError(
                "Unknown preset '\(name)'. Run: razer-chroma-status presets"
            )
            throw ExitCode(64)
        }

        let brightnessRaw = preset.brightnessValue
        let brightnessReport = RazerCommand.brightness(brightnessRaw)
        let colorReport = RazerCommand.staticColor(
            r: preset.r, g: preset.g, b: preset.b)

        if dryRun {
            print("brightness report: \(formatHexReport(brightnessReport))")
            print("static report: \(formatHexReport(colorReport))")
            if json {
                let pct = brightnessPercent(brightnessRaw)
                let colorStr = formatColor(
                    r: preset.r, g: preset.g, b: preset.b)
                print(
                    "{\"ok\":true,\"mode\":\"static\",\"name\":\"\(preset.name)\","
                        + "\"color\":\"\(colorStr)\","
                        + "\"brightness\":\(brightnessRaw),"
                        + "\"brightness_percent\":\(pct)}"
                )
            }
            return
        }

        let device = try openDevice()
        defer { device.close() }

        try sendAndValidate(
            device: device, report: brightnessReport, label: "brightness")
        try sendAndValidate(
            device: device, report: colorReport, label: "static")

        let pct = brightnessPercent(brightnessRaw)
        let colorStr = formatColor(r: preset.r, g: preset.g, b: preset.b)

        let stateManager = StateManager()
        let state = DeviceState(
            mode: "static",
            name: preset.name,
            color: colorStr,
            brightness: brightnessRaw,
            brightnessPercent: pct
        )
        try stateManager.write(state)

        if json {
            print(
                "{\"ok\":true,\"mode\":\"static\",\"name\":\"\(preset.name)\","
                    + "\"color\":\"\(colorStr)\","
                    + "\"brightness\":\(brightnessRaw),"
                    + "\"brightness_percent\":\(pct)}"
            )
        } else {
            print(
                "Set Razer dock to \(preset.name): \(colorStr) at \(brightnessRaw)/255 (\(pct)%)."
            )
        }
    }
}

// MARK: - breathe

struct Breathe: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Breathing (pulse) effect",
        discussion: """
            Modes:
              Single color:  breathe '#0048ff'
              Dual color:    breathe '#0048ff' '#00aa44'
              Random colors: breathe --random
            """
    )

    @Argument(help: "One or two colors in #RRGGBB format")
    var colors: [String] = []

    @Flag(help: "Cycle through random colors")
    var random: Bool = false

    @Option(help: "Brightness as 0-100 percent")
    var brightness: Int = 20

    @Flag(help: "Output JSON")
    var json: Bool = false

    @Flag(help: "Print reports without sending")
    var dryRun: Bool = false

    func validate() throws {
        if !random && colors.isEmpty {
            throw ValidationError("Provide at least one color, or use --random")
        }
        if random && !colors.isEmpty {
            throw ValidationError("--random does not take color arguments")
        }
        if colors.count > 2 {
            throw ValidationError("At most two colors (got \(colors.count))")
        }
    }

    func run() throws {
        guard let brightnessRaw = parseBrightness(String(brightness)) else {
            printError("Invalid brightness. Use 0-100 percent or 0-255.")
            throw ExitCode(64)
        }

        let brightnessReport = RazerCommand.brightness(brightnessRaw)
        let effectReport: RazerReport
        let modeName: String

        if random {
            effectReport = RazerCommand.breathingRandom()
            modeName = "breathing-random"
        } else if colors.count == 2 {
            guard let c1 = parseColor(colors[0]) else {
                printError("Invalid color '\(colors[0])'. Use #RRGGBB.")
                throw ExitCode(64)
            }
            guard let c2 = parseColor(colors[1]) else {
                printError("Invalid color '\(colors[1])'. Use #RRGGBB.")
                throw ExitCode(64)
            }
            effectReport = RazerCommand.breathingDual(
                r1: c1.r, g1: c1.g, b1: c1.b,
                r2: c2.r, g2: c2.g, b2: c2.b)
            modeName = "breathing-dual"
        } else {
            guard let c = parseColor(colors[0]) else {
                printError("Invalid color '\(colors[0])'. Use #RRGGBB.")
                throw ExitCode(64)
            }
            effectReport = RazerCommand.breathingSingle(r: c.r, g: c.g, b: c.b)
            modeName = "breathing"
        }

        if dryRun {
            print("brightness report: \(formatHexReport(brightnessReport))")
            print("breathe report: \(formatHexReport(effectReport))")
            if json {
                print("{\"ok\":true,\"mode\":\"\(modeName)\"}")
            }
            return
        }

        let device = try openDevice()
        defer { device.close() }

        try sendAndValidate(device: device, report: brightnessReport, label: "brightness")
        try sendAndValidate(device: device, report: effectReport, label: "breathe")

        let pct = brightnessPercent(brightnessRaw)
        let stateManager = StateManager()

        if random {
            let state = DeviceState(
                mode: "breathing-random", name: "breathing-random",
                color: "#000000", brightness: brightnessRaw, brightnessPercent: pct)
            try stateManager.write(state)
            if json {
                print("{\"ok\":true,\"mode\":\"breathing-random\",\"brightness\":\(brightnessRaw),\"brightness_percent\":\(pct)}")
            } else {
                print("Set Razer dock to breathing random at \(brightnessRaw)/255 (\(pct)%).")
            }
        } else if colors.count == 2 {
            let c1 = parseColor(colors[0])!
            let c2 = parseColor(colors[1])!
            let color1 = formatColor(r: c1.r, g: c1.g, b: c1.b)
            let color2 = formatColor(r: c2.r, g: c2.g, b: c2.b)
            let state = DeviceState(
                mode: "breathing-dual", name: "breathing-dual",
                color: color1, brightness: brightnessRaw, brightnessPercent: pct)
            try stateManager.write(state)
            if json {
                print("{\"ok\":true,\"mode\":\"breathing-dual\",\"color\":\"\(color1)\",\"color2\":\"\(color2)\",\"brightness\":\(brightnessRaw),\"brightness_percent\":\(pct)}")
            } else {
                print("Set Razer dock to breathing \(color1) / \(color2) at \(brightnessRaw)/255 (\(pct)%).")
            }
        } else {
            let c = parseColor(colors[0])!
            let colorStr = formatColor(r: c.r, g: c.g, b: c.b)
            let state = DeviceState(
                mode: "breathing", name: "breathing",
                color: colorStr, brightness: brightnessRaw, brightnessPercent: pct)
            try stateManager.write(state)
            if json {
                print("{\"ok\":true,\"mode\":\"breathing\",\"color\":\"\(colorStr)\",\"brightness\":\(brightnessRaw),\"brightness_percent\":\(pct)}")
            } else {
                print("Set Razer dock to breathing \(colorStr) at \(brightnessRaw)/255 (\(pct)%).")
            }
        }
    }
}

// MARK: - off

struct Off: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Turn off the dock RGB"
    )

    @Flag(help: "Output JSON")
    var json: Bool = false

    @Flag(help: "Print reports without sending")
    var dryRun: Bool = false

    func run() throws {
        let offReport = RazerCommand.off()

        if dryRun {
            print("off report: \(formatHexReport(offReport))")
            if json {
                print("{\"ok\":true,\"mode\":\"off\"}")
            }
            return
        }

        let device = try openDevice()
        defer { device.close() }

        try sendAndValidate(
            device: device, report: offReport, label: "off")

        let stateManager = StateManager()
        let state = DeviceState(
            mode: "off",
            name: "off",
            color: "#000000",
            brightness: 0,
            brightnessPercent: 0
        )
        try stateManager.write(state)

        if json {
            print("{\"ok\":true,\"mode\":\"off\"}")
        } else {
            print("Turned Razer dock RGB off.")
        }
    }
}

// MARK: - brightness

struct Brightness: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Set brightness only"
    )

    @Argument(help: "Brightness 0-100 percent or 0-255 raw")
    var value: Int

    @Flag(help: "Output JSON")
    var json: Bool = false

    @Flag(help: "Print reports without sending")
    var dryRun: Bool = false

    func run() throws {
        guard let brightnessRaw = parseBrightness(String(value)) else {
            printError(
                "Invalid brightness. Use 0-100 percent or 0-255."
            )
            throw ExitCode(64)
        }

        let brightnessReport = RazerCommand.brightness(brightnessRaw)

        if dryRun {
            print("brightness report: \(formatHexReport(brightnessReport))")
            if json {
                let pct = brightnessPercent(brightnessRaw)
                print(
                    "{\"ok\":true,\"brightness\":\(brightnessRaw),\"brightness_percent\":\(pct)}"
                )
            }
            return
        }

        let device = try openDevice()
        defer { device.close() }

        try sendAndValidate(
            device: device, report: brightnessReport, label: "brightness")

        let pct = brightnessPercent(brightnessRaw)

        if json {
            print(
                "{\"ok\":true,\"brightness\":\(brightnessRaw),\"brightness_percent\":\(pct)}"
            )
        } else {
            print("Set brightness to \(brightnessRaw)/255 (\(pct)%).")
        }
    }
}

// MARK: - list-devices

struct ListDevices: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list-devices",
        abstract: "List connected Razer docks"
    )

    @Flag(help: "Output JSON")
    var json: Bool = false

    func run() {
        let chroma = RazerUSBDevice.isPresent(
            vendorId: RazerConstants.vendorId,
            productId: RazerConstants.dockChromaPid)
        let tb = RazerUSBDevice.isPresent(
            vendorId: RazerConstants.vendorId,
            productId: RazerConstants.dockTBPid)

        if json {
            var entries: [String] = []
            if chroma {
                entries.append(
                    "{\"name\":\"Razer Thunderbolt 4 Dock Chroma\","
                        + "\"vid\":\"1532\",\"pid\":\"0F21\",\"rgb_control\":true}"
                )
            }
            if tb {
                entries.append(
                    "{\"name\":\"Razer Thunderbolt 4 Dock\","
                        + "\"vid\":\"1532\",\"pid\":\"122E\",\"rgb_control\":false}"
                )
            }
            print("{\"devices\":[\(entries.joined(separator: ","))]}")
        } else {
            print(
                "Razer Thunderbolt 4 Dock Chroma 1532:0F21 RGB control: \(chroma ? "present" : "not found")"
            )
            print(
                "Razer Thunderbolt 4 Dock        1532:122E RGB control: no, dock function device: \(tb ? "present" : "not found")"
            )
        }
    }
}

// MARK: - status

struct Status: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Show current device state"
    )

    @Flag(help: "Output JSON")
    var json: Bool = false

    func run() {
        let present = RazerUSBDevice.isPresent(
            vendorId: RazerConstants.vendorId,
            productId: RazerConstants.dockChromaPid)
        let stateManager = StateManager()
        let state = stateManager.read()

        let presentStr = present ? "true" : "false"

        if let state = state {
            if json {
                // Manually construct JSON to keep the CLI/API status format stable.
                // The last_applied block embeds the state fields inline.
                print(
                    "{\"device_present\":\(presentStr),\"state_known\":true,"
                        + "\"last_applied\":{"
                        + "\"mode\":\"\(state.mode)\","
                        + "\"name\":\"\(state.name)\","
                        + "\"color\":\"\(state.color)\","
                        + "\"brightness\":\(state.brightness),"
                        + "\"brightness_percent\":\(state.brightnessPercent),"
                        + "\"device\":\"\(state.device)\","
                        + "\"vid\":\"\(state.vid)\","
                        + "\"pid\":\"\(state.pid)\""
                        + "}}"
                )
            } else {
                print("Device present: \(present ? "yes" : "no")")
                print("Last applied state:")
                print("  mode: \(state.mode)")
                print("  name: \(state.name)")
                print("  color: \(state.color)")
                print("  brightness: \(state.brightness)/255 (\(state.brightnessPercent)%)")
                print("  device: \(state.device)")
            }
        } else {
            if json {
                print(
                    "{\"device_present\":\(presentStr),\"state_known\":false,"
                        + "\"device\":\"Razer Thunderbolt 4 Dock Chroma\","
                        + "\"vid\":\"1532\",\"pid\":\"0F21\"}"
                )
            } else {
                print("Device present: \(present ? "yes" : "no")")
                print(
                    "No local state file yet: \(stateManager.statePath.path)"
                )
            }
        }
    }
}

// MARK: - presets

struct PresetsCmd: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "presets",
        abstract: "List available presets"
    )

    @Flag(help: "Output JSON")
    var json: Bool = false

    func run() {
        if json {
            let entries = Presets.all.map { p in
                "{\"name\":\"\(p.name)\","
                    + "\"color\":\"\(p.color)\","
                    + "\"brightness_percent\":\(p.brightnessPercent),"
                    + "\"description\":\"\(p.description)\"}"
            }
            print("{\"presets\":[\(entries.joined(separator: ","))]}")
        } else {
            for p in Presets.all {
                print(
                    String(
                        format: "%-10s %-8s %3u%%  %s",
                        (p.name as NSString).utf8String!,
                        (p.color as NSString).utf8String!,
                        p.brightnessPercent,
                        (p.description as NSString).utf8String!
                    )
                )
            }
        }
    }
}
