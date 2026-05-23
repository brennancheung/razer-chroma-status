import XCTest
@testable import RazerPresets

final class RazerPresetsTests: XCTestCase {

    // MARK: - Preset data integrity

    func testPresetsCount() {
        XCTAssertEqual(Presets.all.count, 9)
    }

    func testPresetOn() {
        let p = Presets.find(name: "on")
        XCTAssertNotNil(p)
        XCTAssertEqual(p?.name, "on")
        XCTAssertEqual(p?.color, "#300070")
        XCTAssertEqual(p?.brightnessPercent, 20)
        XCTAssertEqual(p?.description, "dim deep royal purple")
    }

    func testPresetIdle() {
        let p = Presets.find(name: "idle")
        XCTAssertNotNil(p)
        XCTAssertEqual(p?.name, "idle")
        XCTAssertEqual(p?.color, "#22004f")
        XCTAssertEqual(p?.brightnessPercent, 12)
        XCTAssertEqual(p?.description, "very dim purple")
    }

    func testPresetRunning() {
        let p = Presets.find(name: "running")
        XCTAssertNotNil(p)
        XCTAssertEqual(p?.name, "running")
        XCTAssertEqual(p?.color, "#0048ff")
        XCTAssertEqual(p?.brightnessPercent, 28)
        XCTAssertEqual(p?.description, "blue, work in progress")
    }

    func testPresetBusy() {
        let p = Presets.find(name: "busy")
        XCTAssertNotNil(p)
        XCTAssertEqual(p?.name, "busy")
        XCTAssertEqual(p?.color, "#00a0ff")
        XCTAssertEqual(p?.brightnessPercent, 28)
        XCTAssertEqual(p?.description, "cyan-blue, active/busy")
    }

    func testPresetSuccess() {
        let p = Presets.find(name: "success")
        XCTAssertNotNil(p)
        XCTAssertEqual(p?.name, "success")
        XCTAssertEqual(p?.color, "#00aa44")
        XCTAssertEqual(p?.brightnessPercent, 30)
        XCTAssertEqual(p?.description, "green, success")
    }

    func testPresetFailure() {
        let p = Presets.find(name: "failure")
        XCTAssertNotNil(p)
        XCTAssertEqual(p?.name, "failure")
        XCTAssertEqual(p?.color, "#cc0033")
        XCTAssertEqual(p?.brightnessPercent, 35)
        XCTAssertEqual(p?.description, "red, failure")
    }

    func testPresetWarning() {
        let p = Presets.find(name: "warning")
        XCTAssertNotNil(p)
        XCTAssertEqual(p?.name, "warning")
        XCTAssertEqual(p?.color, "#ff8c00")
        XCTAssertEqual(p?.brightnessPercent, 30)
        XCTAssertEqual(p?.description, "amber, warning")
    }

    func testPresetRecording() {
        let p = Presets.find(name: "recording")
        XCTAssertNotNil(p)
        XCTAssertEqual(p?.name, "recording")
        XCTAssertEqual(p?.color, "#ff0022")
        XCTAssertEqual(p?.brightnessPercent, 25)
        XCTAssertEqual(p?.description, "red, microphone/recording")
    }

    func testPresetMeeting() {
        let p = Presets.find(name: "meeting")
        XCTAssertNotNil(p)
        XCTAssertEqual(p?.name, "meeting")
        XCTAssertEqual(p?.color, "#9a4dff")
        XCTAssertEqual(p?.brightnessPercent, 25)
        XCTAssertEqual(p?.description, "purple, meeting/focus")
    }

    func testPresetOrderMatchesProductDefaults() {
        let expectedNames = ["on", "idle", "running", "busy", "success", "failure", "warning", "recording", "meeting"]
        XCTAssertEqual(Presets.all.map(\.name), expectedNames)
    }

    // MARK: - Preset computed properties: RGB extraction

    func testPresetOnRGB() {
        let p = Presets.find(name: "on")!
        XCTAssertEqual(p.r, 0x30)
        XCTAssertEqual(p.g, 0x00)
        XCTAssertEqual(p.b, 0x70)
    }

    func testPresetIdleRGB() {
        let p = Presets.find(name: "idle")!
        XCTAssertEqual(p.r, 0x22)
        XCTAssertEqual(p.g, 0x00)
        XCTAssertEqual(p.b, 0x4F)
    }

    func testPresetRunningRGB() {
        let p = Presets.find(name: "running")!
        XCTAssertEqual(p.r, 0x00)
        XCTAssertEqual(p.g, 0x48)
        XCTAssertEqual(p.b, 0xFF)
    }

    func testPresetBusyRGB() {
        let p = Presets.find(name: "busy")!
        XCTAssertEqual(p.r, 0x00)
        XCTAssertEqual(p.g, 0xA0)
        XCTAssertEqual(p.b, 0xFF)
    }

    func testPresetSuccessRGB() {
        let p = Presets.find(name: "success")!
        XCTAssertEqual(p.r, 0x00)
        XCTAssertEqual(p.g, 0xAA)
        XCTAssertEqual(p.b, 0x44)
    }

    func testPresetFailureRGB() {
        let p = Presets.find(name: "failure")!
        XCTAssertEqual(p.r, 0xCC)
        XCTAssertEqual(p.g, 0x00)
        XCTAssertEqual(p.b, 0x33)
    }

    func testPresetWarningRGB() {
        let p = Presets.find(name: "warning")!
        XCTAssertEqual(p.r, 0xFF)
        XCTAssertEqual(p.g, 0x8C)
        XCTAssertEqual(p.b, 0x00)
    }

    func testPresetRecordingRGB() {
        let p = Presets.find(name: "recording")!
        XCTAssertEqual(p.r, 0xFF)
        XCTAssertEqual(p.g, 0x00)
        XCTAssertEqual(p.b, 0x22)
    }

    func testPresetMeetingRGB() {
        let p = Presets.find(name: "meeting")!
        XCTAssertEqual(p.r, 0x9A)
        XCTAssertEqual(p.g, 0x4D)
        XCTAssertEqual(p.b, 0xFF)
    }

    // MARK: - Preset computed properties: brightnessValue

    func testBrightnessValueOn() {
        // 20% -> (20 * 255 + 50) / 100 = 5150 / 100 = 51
        let p = Presets.find(name: "on")!
        XCTAssertEqual(p.brightnessValue, 51)
    }

    func testBrightnessValueIdle() {
        // 12% -> (12 * 255 + 50) / 100 = 3110 / 100 = 31
        let p = Presets.find(name: "idle")!
        XCTAssertEqual(p.brightnessValue, 31)
    }

    func testBrightnessValueRunning() {
        // 28% -> (28 * 255 + 50) / 100 = 7190 / 100 = 71
        let p = Presets.find(name: "running")!
        XCTAssertEqual(p.brightnessValue, 71)
    }

    func testBrightnessValueBusy() {
        // 28% -> 71
        let p = Presets.find(name: "busy")!
        XCTAssertEqual(p.brightnessValue, 71)
    }

    func testBrightnessValueSuccess() {
        // 30% -> (30 * 255 + 50) / 100 = 7700 / 100 = 77
        let p = Presets.find(name: "success")!
        XCTAssertEqual(p.brightnessValue, 77)
    }

    func testBrightnessValueFailure() {
        // 35% -> (35 * 255 + 50) / 100 = 8975 / 100 = 89
        let p = Presets.find(name: "failure")!
        XCTAssertEqual(p.brightnessValue, 89)
    }

    func testBrightnessValueWarning() {
        // 30% -> 77
        let p = Presets.find(name: "warning")!
        XCTAssertEqual(p.brightnessValue, 77)
    }

    func testBrightnessValueRecording() {
        // 25% -> (25 * 255 + 50) / 100 = 6425 / 100 = 64
        let p = Presets.find(name: "recording")!
        XCTAssertEqual(p.brightnessValue, 64)
    }

    func testBrightnessValueMeeting() {
        // 25% -> 64
        let p = Presets.find(name: "meeting")!
        XCTAssertEqual(p.brightnessValue, 64)
    }

    // MARK: - Presets.find

    func testFindEachPresetByName() {
        let names = ["on", "idle", "running", "busy", "success", "failure", "warning", "recording", "meeting"]
        for name in names {
            let found = Presets.find(name: name)
            XCTAssertNotNil(found, "Expected to find preset '\(name)'")
            XCTAssertEqual(found?.name, name)
        }
    }

    func testFindUnknownPresetReturnsNil() {
        XCTAssertNil(Presets.find(name: "nonexistent"))
        XCTAssertNil(Presets.find(name: ""))
        XCTAssertNil(Presets.find(name: "off"))
        XCTAssertNil(Presets.find(name: "custom"))
    }

    func testFindIsCaseSensitive() {
        XCTAssertNil(Presets.find(name: "On"))
        XCTAssertNil(Presets.find(name: "ON"))
        XCTAssertNil(Presets.find(name: "Running"))
        XCTAssertNil(Presets.find(name: "RUNNING"))
        XCTAssertNil(Presets.find(name: "SUCCESS"))
        XCTAssertNil(Presets.find(name: "Failure"))
        // But lowercase works
        XCTAssertNotNil(Presets.find(name: "on"))
        XCTAssertNotNil(Presets.find(name: "running"))
    }

    // MARK: - parseColor: valid inputs

    func testParseColorWithHash() {
        let rgb = parseColor("#ff8c00")
        XCTAssertNotNil(rgb)
        XCTAssertEqual(rgb?.r, 0xFF)
        XCTAssertEqual(rgb?.g, 0x8C)
        XCTAssertEqual(rgb?.b, 0x00)
    }

    func testParseColorWithoutHash() {
        let rgb = parseColor("ff8c00")
        XCTAssertNotNil(rgb)
        XCTAssertEqual(rgb?.r, 0xFF)
        XCTAssertEqual(rgb?.g, 0x8C)
        XCTAssertEqual(rgb?.b, 0x00)
    }

    func testParseColorBlack() {
        let rgb = parseColor("#000000")
        XCTAssertNotNil(rgb)
        XCTAssertEqual(rgb?.r, 0)
        XCTAssertEqual(rgb?.g, 0)
        XCTAssertEqual(rgb?.b, 0)
    }

    func testParseColorWhite() {
        let rgb = parseColor("#FFFFFF")
        XCTAssertNotNil(rgb)
        XCTAssertEqual(rgb?.r, 255)
        XCTAssertEqual(rgb?.g, 255)
        XCTAssertEqual(rgb?.b, 255)
    }

    func testParseColorOnPreset() {
        let rgb = parseColor("#300070")
        XCTAssertNotNil(rgb)
        XCTAssertEqual(rgb?.r, 0x30)
        XCTAssertEqual(rgb?.g, 0x00)
        XCTAssertEqual(rgb?.b, 0x70)
    }

    func testParseColorMixedCase() {
        let rgb = parseColor("#aAbBcC")
        XCTAssertNotNil(rgb)
        XCTAssertEqual(rgb?.r, 0xAA)
        XCTAssertEqual(rgb?.g, 0xBB)
        XCTAssertEqual(rgb?.b, 0xCC)
    }

    // MARK: - parseColor: invalid inputs

    func testParseColorInvalidWord() {
        XCTAssertNil(parseColor("nope"))
    }

    func testParseColorShortHex() {
        XCTAssertNil(parseColor("#fff"))
    }

    func testParseColorInvalidHexChars() {
        XCTAssertNil(parseColor("#gggggg"))
    }

    func testParseColorEmpty() {
        XCTAssertNil(parseColor(""))
    }

    func testParseColorFiveChars() {
        XCTAssertNil(parseColor("#12345"))
    }

    func testParseColorSevenChars() {
        XCTAssertNil(parseColor("#1234567"))
    }

    func testParseColorHashOnly() {
        XCTAssertNil(parseColor("#"))
    }

    func testParseColorOneChar() {
        XCTAssertNil(parseColor("F"))
    }

    func testParseColorFourChars() {
        XCTAssertNil(parseColor("#ABCD"))
    }

    // MARK: - parseBrightness: percent values (0-100)

    func testParseBrightnessZero() {
        // 0% -> (0 * 255 + 50) / 100 = 0
        XCTAssertEqual(parseBrightness("0"), 0)
    }

    func testParseBrightness50() {
        // 50% -> (50 * 255 + 50) / 100 = 12800 / 100 = 128
        XCTAssertEqual(parseBrightness("50"), 128)
    }

    func testParseBrightness100() {
        // 100% -> (100 * 255 + 50) / 100 = 25550 / 100 = 255
        XCTAssertEqual(parseBrightness("100"), 255)
    }

    func testParseBrightness20() {
        // Percent-to-byte conversion: (20 * 255 + 50) / 100 = 51
        XCTAssertEqual(parseBrightness("20"), 51)
    }

    func testParseBrightness12() {
        // Percent-to-byte conversion: (12 * 255 + 50) / 100 = 31
        XCTAssertEqual(parseBrightness("12"), 31)
    }

    func testParseBrightness28() {
        // Percent-to-byte conversion: (28 * 255 + 50) / 100 = 71
        XCTAssertEqual(parseBrightness("28"), 71)
    }

    func testParseBrightness30() {
        // Percent-to-byte conversion: (30 * 255 + 50) / 100 = 77
        XCTAssertEqual(parseBrightness("30"), 77)
    }

    func testParseBrightness35() {
        // Percent-to-byte conversion: (35 * 255 + 50) / 100 = 89
        XCTAssertEqual(parseBrightness("35"), 89)
    }

    func testParseBrightness25() {
        // Percent-to-byte conversion: (25 * 255 + 50) / 100 = 64
        XCTAssertEqual(parseBrightness("25"), 64)
    }

    func testParseBrightness1() {
        // 1% -> (1 * 255 + 50) / 100 = 3
        XCTAssertEqual(parseBrightness("1"), 3)
    }

    // MARK: - parseBrightness: raw byte values (101-255)

    func testParseBrightnessRaw101() {
        XCTAssertEqual(parseBrightness("101"), 101)
    }

    func testParseBrightnessRaw200() {
        XCTAssertEqual(parseBrightness("200"), 200)
    }

    func testParseBrightnessRaw255() {
        XCTAssertEqual(parseBrightness("255"), 255)
    }

    func testParseBrightnessRaw128() {
        XCTAssertEqual(parseBrightness("128"), 128)
    }

    // MARK: - parseBrightness: invalid inputs

    func testParseBrightnessNegative() {
        XCTAssertNil(parseBrightness("-1"))
    }

    func testParseBrightness256() {
        XCTAssertNil(parseBrightness("256"))
    }

    func testParseBrightnessAlpha() {
        XCTAssertNil(parseBrightness("abc"))
    }

    func testParseBrightnessEmpty() {
        XCTAssertNil(parseBrightness(""))
    }

    func testParseBrightnessFloat() {
        XCTAssertNil(parseBrightness("50.5"))
    }

    func testParseBrightnessLargeNumber() {
        XCTAssertNil(parseBrightness("1000"))
    }

    func testParseBrightnessWhitespace() {
        XCTAssertNil(parseBrightness(" 50"))
    }

    // MARK: - brightnessPercent (reverse conversion: 0-255 -> 0-100)

    func testBrightnessPercentZero() {
        // (0 * 100 + 127) / 255 = 0
        XCTAssertEqual(brightnessPercent(0), 0)
    }

    func testBrightnessPercent51() {
        // (51 * 100 + 127) / 255 = 5227 / 255 = 20
        XCTAssertEqual(brightnessPercent(51), 20)
    }

    func testBrightnessPercent128() {
        // (128 * 100 + 127) / 255 = 12927 / 255 = 50
        XCTAssertEqual(brightnessPercent(128), 50)
    }

    func testBrightnessPercent255() {
        // (255 * 100 + 127) / 255 = 25627 / 255 = 100
        XCTAssertEqual(brightnessPercent(255), 100)
    }

    func testBrightnessPercent31() {
        // (31 * 100 + 127) / 255 = 3227 / 255 = 12
        XCTAssertEqual(brightnessPercent(31), 12)
    }

    func testBrightnessPercent71() {
        // (71 * 100 + 127) / 255 = 7227 / 255 = 28
        XCTAssertEqual(brightnessPercent(71), 28)
    }

    func testBrightnessPercent77() {
        // (77 * 100 + 127) / 255 = 7827 / 255 = 30
        XCTAssertEqual(brightnessPercent(77), 30)
    }

    func testBrightnessPercent89() {
        // (89 * 100 + 127) / 255 = 9027 / 255 = 35
        XCTAssertEqual(brightnessPercent(89), 35)
    }

    func testBrightnessPercent64() {
        // (64 * 100 + 127) / 255 = 6527 / 255 = 25
        XCTAssertEqual(brightnessPercent(64), 25)
    }

    // MARK: - Round-trip: percent -> brightnessValue -> brightnessPercent

    func testRoundTripAllPresets() {
        // Verify that for each preset, converting percent -> raw -> percent gives back the original
        for preset in Presets.all {
            let raw = preset.brightnessValue
            let backToPercent = brightnessPercent(raw)
            XCTAssertEqual(
                backToPercent, preset.brightnessPercent,
                "Round-trip failed for preset '\(preset.name)': \(preset.brightnessPercent)% -> \(raw) -> \(backToPercent)%"
            )
        }
    }
}
