import SwiftUI
import RazerPresets
import RazerProtocol
import RazerState
import RazerUSB

@main
struct RazerChromaMenuBarApp: App {
    @State private var currentState: DeviceState? = StateManager().read()
    @State private var deviceConnected: Bool = RazerUSBDevice.isPresent(
        vendorId: RazerConstants.vendorId,
        productId: RazerConstants.dockChromaPid
    )
    @State private var lastError: String?

    var body: some Scene {
        MenuBarExtra("Razer Chroma", systemImage: "light.max") {
            // -- Status section --
            statusSection

            Divider()

            // -- Presets section --
            presetsSection

            Divider()

            // -- Quick actions --
            Button("Off") {
                applyOff()
            }

            Divider()

            // -- Breathing section --
            breathingSection

            Divider()

            // -- Bottom --
            Button("Refresh Status") {
                refreshState()
            }
            .keyboardShortcut("r")

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }

    // MARK: - Status Section

    @ViewBuilder
    private var statusSection: some View {
        if deviceConnected {
            Text("Dock: Connected")
        } else {
            Text("Dock: Disconnected")
        }

        if let state = currentState {
            let modeLabel = stateDescription(state)
            Text(modeLabel)
                .font(.caption)
        } else {
            Text("No state on disk")
                .font(.caption)
        }

        if let error = lastError {
            Text(error)
                .font(.caption)
        }
    }

    // MARK: - Presets Section

    @ViewBuilder
    private var presetsSection: some View {
        ForEach(Presets.all, id: \.name) { preset in
            Button {
                applyPreset(preset)
            } label: {
                let isActive = currentState?.name == preset.name && currentState?.mode == "static"
                let check = isActive ? "  ✓" : ""
                Text("\(preset.name) — \(preset.description)\(check)")
            }
        }
    }

    // MARK: - Breathing Section

    @ViewBuilder
    private var breathingSection: some View {
        Text("Breathing")
            .font(.caption)

        Button("Breathing (current color)") {
            applyBreathingCurrent()
        }

        Button("Breathing Random") {
            applyBreathingRandom()
        }
    }

    // MARK: - Device Commands

    private func applyPreset(_ preset: Preset) {
        lastError = nil
        guard let device = openDevice() else { return }
        defer { device.close() }

        let brightnessReport = RazerCommand.brightness(preset.brightnessValue)
        let colorReport = RazerCommand.staticColor(r: preset.r, g: preset.g, b: preset.b)

        do {
            _ = try device.sendReport(brightnessReport)
            _ = try device.sendReport(colorReport)
        } catch {
            lastError = "Send failed: \(error)"
            return
        }

        let state = DeviceState(
            mode: "static",
            name: preset.name,
            color: preset.color,
            brightness: preset.brightnessValue,
            brightnessPercent: preset.brightnessPercent
        )
        try? StateManager().write(state)
        refreshState()
    }

    private func applyOff() {
        lastError = nil
        guard let device = openDevice() else { return }
        defer { device.close() }

        let offReport = RazerCommand.off()
        do {
            _ = try device.sendReport(offReport)
        } catch {
            lastError = "Send failed: \(error)"
            return
        }

        let state = DeviceState(
            mode: "off",
            name: "off",
            color: "#000000",
            brightness: 0,
            brightnessPercent: 0
        )
        try? StateManager().write(state)
        refreshState()
    }

    private func applyBreathingCurrent() {
        lastError = nil
        guard let device = openDevice() else { return }
        defer { device.close() }

        // Use the last-set color, or fall back to the default "on" preset color
        let color = currentState?.color ?? "#300070"
        let brightness = currentState?.brightness ?? 51  // 20% of 255
        guard let rgb = parseColor(color) else {
            lastError = "Invalid stored color"
            device.close()
            return
        }

        let brightnessReport = RazerCommand.brightness(brightness)
        let breatheReport = RazerCommand.breathingSingle(r: rgb.r, g: rgb.g, b: rgb.b)

        do {
            _ = try device.sendReport(brightnessReport)
            _ = try device.sendReport(breatheReport)
        } catch {
            lastError = "Send failed: \(error)"
            return
        }

        let pct = brightnessPercent(brightness)
        let state = DeviceState(
            mode: "breathing",
            name: "breathing",
            color: color,
            brightness: brightness,
            brightnessPercent: pct
        )
        try? StateManager().write(state)
        refreshState()
    }

    private func applyBreathingRandom() {
        lastError = nil
        guard let device = openDevice() else { return }
        defer { device.close() }

        let brightness = currentState?.brightness ?? 51
        let brightnessReport = RazerCommand.brightness(brightness)
        let randomReport = RazerCommand.breathingRandom()

        do {
            _ = try device.sendReport(brightnessReport)
            _ = try device.sendReport(randomReport)
        } catch {
            lastError = "Send failed: \(error)"
            return
        }

        let pct = brightnessPercent(brightness)
        let state = DeviceState(
            mode: "breathing-random",
            name: "breathing-random",
            color: "#000000",
            brightness: brightness,
            brightnessPercent: pct
        )
        try? StateManager().write(state)
        refreshState()
    }

    // MARK: - Helpers

    private func openDevice() -> RazerUSBDevice? {
        let device = RazerUSBDevice.find(
            vendorId: RazerConstants.vendorId,
            productId: RazerConstants.dockChromaPid
        )
        if device == nil {
            lastError = "Device not found"
            deviceConnected = false
        }
        return device
    }

    private func refreshState() {
        currentState = StateManager().read()
        deviceConnected = RazerUSBDevice.isPresent(
            vendorId: RazerConstants.vendorId,
            productId: RazerConstants.dockChromaPid
        )
    }

    private func stateDescription(_ state: DeviceState) -> String {
        switch state.mode {
        case "off":
            return "Mode: off"
        case "static":
            return "\(state.name): \(state.color) at \(state.brightnessPercent)%"
        case "breathing":
            return "Breathing: \(state.color) at \(state.brightnessPercent)%"
        case "breathing-random":
            return "Breathing random at \(state.brightnessPercent)%"
        case "breathing-dual":
            return "Breathing dual: \(state.color) at \(state.brightnessPercent)%"
        default:
            return "\(state.mode): \(state.color)"
        }
    }
}
