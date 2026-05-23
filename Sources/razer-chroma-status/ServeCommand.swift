import ArgumentParser
import Foundation
import Hummingbird
import NIOCore
import RazerPresets
import RazerProtocol
import RazerState
import RazerUSB

// MARK: - Serve Command

struct Serve: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "serve",
        abstract: "Start an HTTP server with web UI for controlling the dock"
    )

    @Option(help: "Host to bind to")
    var host: String = "127.0.0.1"

    @Option(help: "Port to listen on")
    var port: Int = 8765

    func run() async throws {
        guard #available(macOS 14.0, *) else {
            printError("The serve command requires macOS 14.0 or later.")
            throw ExitCode(1)
        }
        try await startServer(host: host, port: port)
    }
}

// MARK: - Server implementation

@available(macOS 14.0, *)
private func startServer(host: String, port: Int) async throws {
    let router = Router()

    // GET / -- Web UI
    router.get("/") { _, _ in
        Response(
            status: .ok,
            headers: [.contentType: "text/html; charset=utf-8"],
            body: .init(byteBuffer: ByteBuffer(string: serveHTML))
        )
    }

    // GET /health
    router.get("/health") { _, _ in
        jsonResponse(#"{"ok":true}"#)
    }

    // GET /api/status
    router.get("/api/status") { _, _ in
        let present = RazerUSBDevice.isPresent(
            vendorId: RazerConstants.vendorId,
            productId: RazerConstants.dockChromaPid)
        let presentStr = present ? "true" : "false"
        let stateManager = StateManager()
        if let state = stateManager.read() {
            let json =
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
            return jsonResponse(json)
        } else {
            let json =
                "{\"device_present\":\(presentStr),\"state_known\":false,"
                + "\"device\":\"Razer Thunderbolt 4 Dock Chroma\","
                + "\"vid\":\"1532\",\"pid\":\"0F21\"}"
            return jsonResponse(json)
        }
    }

    // GET /api/presets
    router.get("/api/presets") { _, _ in
        let entries = Presets.all.map { p in
            "{\"name\":\"\(p.name)\","
                + "\"color\":\"\(p.color)\","
                + "\"brightness_percent\":\(p.brightnessPercent),"
                + "\"description\":\"\(p.description)\"}"
        }
        return jsonResponse("{\"presets\":[\(entries.joined(separator: ","))]}")
    }

    // POST /api/set
    router.post("/api/set") { request, _ in
        do {
            let body = try await request.body.collect(upTo: 1024 * 1024)
            let json = try JSONSerialization.jsonObject(
                with: Data(buffer: body)) as? [String: Any] ?? [:]

            let colorStr = json["color"] as? String ?? "#300070"
            let brightnessInt = json["brightness"] as? Int ?? 20

            guard let rgb = parseColor(colorStr) else {
                return errorResponse("Invalid color '\(colorStr)'. Use #RRGGBB.")
            }
            guard let brightnessRaw = parseBrightness(String(brightnessInt)) else {
                return errorResponse("Invalid brightness. Use 0-100.")
            }

            let brightnessReport = RazerCommand.brightness(brightnessRaw)
            let colorReport = RazerCommand.staticColor(r: rgb.r, g: rgb.g, b: rgb.b)

            guard let device = RazerUSBDevice.find(
                vendorId: RazerConstants.vendorId,
                productId: RazerConstants.dockChromaPid
            ) else {
                return errorResponse("Device not found. Is the Razer dock connected?")
            }
            defer { device.close() }

            let brightnessResp = try device.sendReport(brightnessReport)
            if brightnessResp.status != 0x02 && brightnessResp.status != 0x01 {
                return errorResponse(
                    "Brightness command failed: status 0x\(String(format: "%02x", brightnessResp.status))")
            }

            let colorResp = try device.sendReport(colorReport)
            if colorResp.status != 0x02 && colorResp.status != 0x01 {
                return errorResponse(
                    "Color command failed: status 0x\(String(format: "%02x", colorResp.status))")
            }

            let pct = brightnessPercent(brightnessRaw)
            let formattedColor = formatColor(r: rgb.r, g: rgb.g, b: rgb.b)

            let stateManager = StateManager()
            let state = DeviceState(
                mode: "static", name: "custom",
                color: formattedColor, brightness: brightnessRaw, brightnessPercent: pct)
            try stateManager.write(state)

            return jsonResponse(
                "{\"ok\":true,\"mode\":\"static\",\"name\":\"custom\","
                    + "\"color\":\"\(formattedColor)\","
                    + "\"brightness\":\(brightnessRaw),"
                    + "\"brightness_percent\":\(pct)}")
        } catch {
            return errorResponse("\(error)")
        }
    }

    // POST /api/mark
    router.post("/api/mark") { request, _ in
        do {
            let body = try await request.body.collect(upTo: 1024 * 1024)
            let json = try JSONSerialization.jsonObject(
                with: Data(buffer: body)) as? [String: Any] ?? [:]

            let name = json["name"] as? String ?? "on"
            guard let preset = Presets.find(name: name) else {
                return errorResponse("Unknown preset '\(name)'.")
            }

            let brightnessRaw = preset.brightnessValue
            let brightnessReport = RazerCommand.brightness(brightnessRaw)
            let colorReport = RazerCommand.staticColor(
                r: preset.r, g: preset.g, b: preset.b)

            guard let device = RazerUSBDevice.find(
                vendorId: RazerConstants.vendorId,
                productId: RazerConstants.dockChromaPid
            ) else {
                return errorResponse("Device not found. Is the Razer dock connected?")
            }
            defer { device.close() }

            let brightnessResp = try device.sendReport(brightnessReport)
            if brightnessResp.status != 0x02 && brightnessResp.status != 0x01 {
                return errorResponse(
                    "Brightness command failed: status 0x\(String(format: "%02x", brightnessResp.status))")
            }

            let colorResp = try device.sendReport(colorReport)
            if colorResp.status != 0x02 && colorResp.status != 0x01 {
                return errorResponse(
                    "Color command failed: status 0x\(String(format: "%02x", colorResp.status))")
            }

            let pct = brightnessPercent(brightnessRaw)
            let formattedColor = formatColor(r: preset.r, g: preset.g, b: preset.b)

            let stateManager = StateManager()
            let state = DeviceState(
                mode: "static", name: preset.name,
                color: formattedColor, brightness: brightnessRaw, brightnessPercent: pct)
            try stateManager.write(state)

            return jsonResponse(
                "{\"ok\":true,\"mode\":\"static\",\"name\":\"\(preset.name)\","
                    + "\"color\":\"\(formattedColor)\","
                    + "\"brightness\":\(brightnessRaw),"
                    + "\"brightness_percent\":\(pct)}")
        } catch {
            return errorResponse("\(error)")
        }
    }

    // POST /api/off
    router.post("/api/off") { request, _ in
        do {
            _ = try? await request.body.collect(upTo: 1024 * 1024)

            let offReport = RazerCommand.off()

            guard let device = RazerUSBDevice.find(
                vendorId: RazerConstants.vendorId,
                productId: RazerConstants.dockChromaPid
            ) else {
                return errorResponse("Device not found. Is the Razer dock connected?")
            }
            defer { device.close() }

            let resp = try device.sendReport(offReport)
            if resp.status != 0x02 && resp.status != 0x01 {
                return errorResponse(
                    "Off command failed: status 0x\(String(format: "%02x", resp.status))")
            }

            let stateManager = StateManager()
            let state = DeviceState(
                mode: "off", name: "off",
                color: "#000000", brightness: 0, brightnessPercent: 0)
            try stateManager.write(state)

            return jsonResponse("{\"ok\":true,\"mode\":\"off\"}")
        } catch {
            return errorResponse("\(error)")
        }
    }

    // POST /api/breathe
    router.post("/api/breathe") { request, _ in
        do {
            let body = try await request.body.collect(upTo: 1024 * 1024)
            let json = try JSONSerialization.jsonObject(
                with: Data(buffer: body)) as? [String: Any] ?? [:]

            let brightnessInt = json["brightness"] as? Int ?? 20
            guard let brightnessRaw = parseBrightness(String(brightnessInt)) else {
                return errorResponse("Invalid brightness. Use 0-100.")
            }

            let isRandom = json["random"] as? Bool ?? false
            let effectReport: RazerReport

            if isRandom {
                effectReport = RazerCommand.breathingRandom()
            } else if let colorStr = json["color"] as? String,
                let color2Str = json["color2"] as? String
            {
                guard let c1 = parseColor(colorStr) else {
                    return errorResponse("Invalid color '\(colorStr)'. Use #RRGGBB.")
                }
                guard let c2 = parseColor(color2Str) else {
                    return errorResponse("Invalid color2 '\(color2Str)'. Use #RRGGBB.")
                }
                effectReport = RazerCommand.breathingDual(
                    r1: c1.r, g1: c1.g, b1: c1.b,
                    r2: c2.r, g2: c2.g, b2: c2.b)
            } else if let colorStr = json["color"] as? String {
                guard let c = parseColor(colorStr) else {
                    return errorResponse("Invalid color '\(colorStr)'. Use #RRGGBB.")
                }
                effectReport = RazerCommand.breathingSingle(r: c.r, g: c.g, b: c.b)
            } else {
                return errorResponse(
                    "Provide 'color', 'color'+'color2', or 'random':true.")
            }

            let brightnessReport = RazerCommand.brightness(brightnessRaw)

            guard let device = RazerUSBDevice.find(
                vendorId: RazerConstants.vendorId,
                productId: RazerConstants.dockChromaPid
            ) else {
                return errorResponse("Device not found. Is the Razer dock connected?")
            }
            defer { device.close() }

            let brightnessResp = try device.sendReport(brightnessReport)
            if brightnessResp.status != 0x02 && brightnessResp.status != 0x01 {
                return errorResponse(
                    "Brightness command failed: status 0x\(String(format: "%02x", brightnessResp.status))")
            }

            let effectResp = try device.sendReport(effectReport)
            if effectResp.status != 0x02 && effectResp.status != 0x01 {
                return errorResponse(
                    "Breathe command failed: status 0x\(String(format: "%02x", effectResp.status))")
            }

            let pct = brightnessPercent(brightnessRaw)
            let stateManager = StateManager()

            if isRandom {
                let state = DeviceState(
                    mode: "breathing-random", name: "breathing-random",
                    color: "#000000", brightness: brightnessRaw, brightnessPercent: pct)
                try stateManager.write(state)
                return jsonResponse(
                    "{\"ok\":true,\"mode\":\"breathing-random\","
                        + "\"brightness\":\(brightnessRaw),\"brightness_percent\":\(pct)}")
            } else if let color2Str = json["color2"] as? String {
                let colorStr = json["color"] as? String ?? "#300070"
                let c1 = parseColor(colorStr)!
                let c2 = parseColor(color2Str)!
                let color1 = formatColor(r: c1.r, g: c1.g, b: c1.b)
                let color2 = formatColor(r: c2.r, g: c2.g, b: c2.b)
                let state = DeviceState(
                    mode: "breathing-dual", name: "breathing-dual",
                    color: color1, brightness: brightnessRaw, brightnessPercent: pct)
                try stateManager.write(state)
                return jsonResponse(
                    "{\"ok\":true,\"mode\":\"breathing-dual\","
                        + "\"color\":\"\(color1)\",\"color2\":\"\(color2)\","
                        + "\"brightness\":\(brightnessRaw),\"brightness_percent\":\(pct)}")
            } else {
                let colorStr = json["color"] as? String ?? "#300070"
                let c = parseColor(colorStr)!
                let formattedColor = formatColor(r: c.r, g: c.g, b: c.b)
                let state = DeviceState(
                    mode: "breathing", name: "breathing",
                    color: formattedColor, brightness: brightnessRaw,
                    brightnessPercent: pct)
                try stateManager.write(state)
                return jsonResponse(
                    "{\"ok\":true,\"mode\":\"breathing\","
                        + "\"color\":\"\(formattedColor)\","
                        + "\"brightness\":\(brightnessRaw),\"brightness_percent\":\(pct)}")
            }
        } catch {
            return errorResponse("\(error)")
        }
    }

    let app = Application(
        router: router,
        configuration: .init(address: .hostname(host, port: port))
    )

    print("Serving http://\(host):\(port)")
    try await app.runService()
}

// MARK: - Response helpers

@available(macOS 14.0, *)
private func jsonResponse(_ body: String) -> Response {
    Response(
        status: .ok,
        headers: [.contentType: "application/json", .cacheControl: "no-store"],
        body: .init(byteBuffer: ByteBuffer(string: body))
    )
}

@available(macOS 14.0, *)
private func errorResponse(_ message: String) -> Response {
    let escaped = message
        .replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\"", with: "\\\"")
    return Response(
        status: .internalServerError,
        headers: [.contentType: "application/json", .cacheControl: "no-store"],
        body: .init(byteBuffer: ByteBuffer(string: "{\"ok\":false,\"error\":\"\(escaped)\"}"))
    )
}

// MARK: - Embedded HTML

private let serveHTML = ##"""
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Razer Chroma Status</title>
  <style>
    :root { color-scheme: dark; font-family: ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }
    body { margin: 0; min-height: 100vh; display: grid; place-items: center; background: radial-gradient(circle at top, #21113a, #08070b 62%); color: #f7f0ff; }
    main { width: min(680px, calc(100vw - 32px)); padding: 28px; border: 1px solid #392354; border-radius: 24px; background: rgba(10, 8, 16, 0.86); box-shadow: 0 24px 80px rgba(0,0,0,.45); }
    h1 { margin: 0 0 6px; font-size: 28px; }
    h2 { margin: 18px 0 8px; font-size: 18px; color: #d8c8f0; }
    p { color: #bdb0cf; }
    .row { display: flex; gap: 14px; flex-wrap: wrap; align-items: center; margin: 18px 0; }
    input[type="color"] { width: 92px; height: 56px; border: 0; background: transparent; }
    input[type="range"] { flex: 1; min-width: 220px; }
    button { border: 1px solid #57377b; border-radius: 999px; background: #1d1130; color: #fff; padding: 10px 15px; cursor: pointer; transition: background 0.15s; }
    button:hover { background: #2c1a47; }
    button.primary { background: #6f36d9; border-color: #8b5cf6; }
    button.primary:hover { background: #7f46e9; }
    button.breathe-btn { background: #1a3050; border-color: #3b7dd8; }
    button.breathe-btn:hover { background: #243d60; }
    button.random-btn { background: #2d1a40; border-color: #9f5cf6; }
    button.random-btn:hover { background: #3d2a50; }
    code, pre { background: #0c0912; border: 1px solid #2a1b3d; border-radius: 12px; }
    pre { padding: 14px; overflow: auto; color: #d8c8f0; font-size: 13px; }
    .pill { border: 1px solid #3d285a; border-radius: 999px; padding: 7px 10px; color: #d8c8f0; }
    .breathe-row { display: flex; gap: 10px; flex-wrap: wrap; align-items: center; margin: 10px 0; }
    .breathe-row label { color: #bdb0cf; font-size: 14px; }
    .breathe-row input[type="color"] { width: 56px; height: 36px; }
  </style>
</head>
<body>
<main>
  <h1>Razer Chroma Status</h1>
  <p>Local-only control for the Razer Thunderbolt 4 Dock Chroma.</p>

  <div class="row">
    <input id="color" type="color" value="#300070">
    <label class="pill">Brightness <span id="brightnessValue">20</span>%</label>
    <input id="brightness" type="range" min="0" max="100" value="20">
    <button class="primary" onclick="setColor()">Set color</button>
    <button class="breathe-btn" onclick="breatheColor()">Breathe</button>
    <button onclick="turnOff()">Off</button>
  </div>

  <div class="breathe-row">
    <label>2nd color (optional):</label>
    <input id="color2" type="color" value="#00aa44">
    <input id="useDual" type="checkbox"> <label for="useDual">Dual color</label>
    <button class="random-btn" onclick="breatheRandom()">Random breathe</button>
  </div>

  <h2>Presets</h2>
  <div class="row" id="presets"></div>

  <h2>API</h2>
  <pre>POST /api/set     {"color":"#300070","brightness":20}
POST /api/mark    {"name":"running"}
POST /api/breathe {"color":"#0048ff"}
POST /api/breathe {"color":"#0048ff","color2":"#00aa44"}
POST /api/breathe {"random":true}
POST /api/off
GET  /api/status
GET  /api/presets</pre>

  <h2>Status</h2>
  <pre id="status">Loading...</pre>
</main>
<script>
const brightness = document.getElementById('brightness');
const brightnessValue = document.getElementById('brightnessValue');
brightness.addEventListener('input', () => brightnessValue.textContent = brightness.value);

async function loadPresets() {
  try {
    const res = await fetch('/api/presets');
    const data = await res.json();
    if (data.presets) {
      document.getElementById('presets').innerHTML = data.presets.map(
        p => `<button onclick="mark('${p.name}')" title="${p.description} (${p.color}, ${p.brightness_percent}%)">${p.name}</button>`
      ).join('');
    }
  } catch {
    document.getElementById('presets').innerHTML = ["on","idle","running","busy","success","failure","warning","recording","meeting"].map(
      name => `<button onclick="mark('${name}')">${name}</button>`
    ).join('');
  }
}

async function api(path, body) {
  const res = await fetch(path, { method: body !== undefined ? 'POST' : 'GET', headers: {'content-type':'application/json'}, body: body !== undefined ? JSON.stringify(body) : undefined });
  const text = await res.text();
  try { return JSON.parse(text); } catch { return {ok: false, raw: text}; }
}

async function refresh() {
  document.getElementById('status').textContent = JSON.stringify(await api('/api/status'), null, 2);
}

async function setColor() {
  await api('/api/set', { color: document.getElementById('color').value, brightness: Number(brightness.value) });
  refresh();
}

async function breatheColor() {
  const body = { color: document.getElementById('color').value, brightness: Number(brightness.value) };
  if (document.getElementById('useDual').checked) {
    body.color2 = document.getElementById('color2').value;
  }
  await api('/api/breathe', body);
  refresh();
}

async function breatheRandom() {
  await api('/api/breathe', { random: true, brightness: Number(brightness.value) });
  refresh();
}

async function mark(name) { await api('/api/mark', {name}); refresh(); }
async function turnOff() { await api('/api/off', {}); refresh(); }

loadPresets();
refresh();
</script>
</body>
</html>
"""##
