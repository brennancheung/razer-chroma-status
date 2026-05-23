# Agent instructions for razer-chroma-status

Read `README.md` before making changes.

## Current direction

The project is a **Swift-first macOS implementation**:

- native macOS menu bar/status item app
- HID/IOKit USB control from Swift
- CLI-style commands for scripts and automation
- minimal local-only HTTP API server
- embedded/static HTML/CSS/JS control UI

Keep the source/runtime implementation Swift-only unless the user explicitly asks otherwise. Avoid adding language sprawl.

## Current code status

The old exploratory C, Python, and Go files have been removed. Do not reintroduce them as implementation dependencies.

Primary source layout:

- `Sources/RazerProtocol` — report layout, CRC, command builders
- `Sources/RazerPresets` — status presets and parsing helpers
- `Sources/RazerState` — persisted last-applied state
- `Sources/RazerUSB` — macOS HID/IOKit access
- `Sources/razer-chroma-status` — CLI and HTTP server
- `Sources/razer-chroma-menubar` — SwiftUI menu bar app

## Device target

Initial supported device:

```text
Razer Thunderbolt 4 Dock Chroma
VID:PID 1532:0F21
```

Do not target `1532:122E` for RGB; that is the dock function device.

## UX/product preferences

- Subtle status indicator, not flashy RGB.
- No cycling by default.
- Default on-state: deep royal purple `#300070`, about 20% brightness.
- Status presets should be first-class: `on`, `idle`, `running`, `success`, `failure`, `warning`, `recording`, `meeting`.
- Local HTTP API should bind to `127.0.0.1` by default.

## Protocol docs

Keep protocol findings in `docs/protocol.md` updated.

Credit upstream protocol work:

- OpenRazer
- librazermacos
