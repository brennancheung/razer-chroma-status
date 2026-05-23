# razer-chroma-status

A tiny Swift/macOS status-light controller for the **Razer Thunderbolt 4 Dock Chroma**.

I had a simple problem: the cycling RGB lights on this dock were sitting right in my field of vision, and I found them annoying and extremely distracting while trying to focus. I just wanted the dock to stop doing the rainbow thing and settle into one calm, subtle color.

I tried the official Razer software. It felt bloated, made me create an account, asked for a bunch of permissions, sent me through macOS security settings, and after several minutes of setup it still did not recognize the dock. So I uninstalled it and tried the obvious nerd solution: see if an agent could write a tiny tool to talk to the dock directly.

It worked faster than the vendor software took to install.

So here it is. This was a quick fix for a problem I personally had. If it helps you too, awesome. Have at it, fork it, change it, ship it, delete half of it, use it as protocol notes — whatever you want.

The default `on` state is a static deep royal purple:

```text
#300070 at ~20% brightness
```

This repo is offered as-is. I do not intend for it to be a heavily maintained product; it is here in case it is useful to someone else with the same dock and the same preference for calm lighting.

## Supported device

Initial supported device:

```text
Razer Thunderbolt 4 Dock Chroma
VID:PID 1532:0F21
```

Do not target `1532:122E` for RGB; that is the dock function device, not the Chroma controller.

## What it includes

- Native Swift USB/HID control for the dock
- A CLI for scripts and quick status changes
- A local-only HTTP API and embedded web UI
- A SwiftUI menu bar app
- Status presets instead of flashy cycling effects by default

The source/runtime implementation is Swift-only. Old exploratory Go, Python, and C prototype files have been removed.

## Build and test

```bash
swift build
swift test
```

Build release binaries:

```bash
swift build -c release --product razer-chroma-status
swift build -c release --product razer-chroma-menubar
```

## Package it for normal humans

Users should not have to dig into `.build/debug`. The repo includes packaging scripts for a real app bundle, a drag-and-drop DMG, and a macOS installer package.

Build everything:

```bash
./scripts/package-release.sh
```

This creates local build artifacts under `dist/`:

```text
dist/Razer Chroma Status.app          # app bundle you can open directly
dist/razer-chroma-status              # standalone CLI binary
dist/Razer-Chroma-Status-0.1.0.dmg    # drag app to Applications
dist/Razer-Chroma-Status-0.1.0.pkg    # installer for app + CLI
```

`dist/` is intentionally gitignored. If you want to share binaries, attach the generated DMG/PKG to a GitHub Release rather than committing them to the repo.

If you only want one artifact:

```bash
./scripts/package-app.sh      # .app bundle + CLI binary
./scripts/package-dmg.sh      # drag-and-drop DMG
./scripts/package-pkg.sh      # installer package
```

Run the packaged menu bar app:

```bash
open "dist/Razer Chroma Status.app"
```

Install the CLI manually, if you are not using the `.pkg` installer:

```bash
install -m 0755 dist/razer-chroma-status /usr/local/bin/razer-chroma-status
```

Notes:

- The `.dmg` is the simple drag-to-Applications option.
- The `.pkg` installs both the app and the CLI:
  - `/Applications/Razer Chroma Status.app`
  - `/usr/local/bin/razer-chroma-status`
- These local packages are ad-hoc signed where applicable, but they are not Developer ID signed or notarized.

## CLI usage

Once installed on your `PATH`:

```bash
razer-chroma-status presets
razer-chroma-status mark on
razer-chroma-status mark running
razer-chroma-status mark success
razer-chroma-status mark failure
razer-chroma-status set '#300070' --brightness 20
razer-chroma-status off
```

Available commands:

```text
set, mark, breathe, off, brightness, list-devices, status, presets, serve
```

Useful examples:

```bash
# Calm default
razer-chroma-status mark on

# Blue while a long command is running, green on success, red on failure
razer-chroma-status mark running
make test && razer-chroma-status mark success || razer-chroma-status mark failure

# Turn the dock light off entirely
razer-chroma-status off

# Inspect known state
razer-chroma-status status --json
```

## Menu bar app

The menu bar app provides quick access to:

- device status
- presets
- off
- breathing current color
- breathing random
- refresh
- quit

Build/run from source:

```bash
swift build --product razer-chroma-menubar
.build/debug/razer-chroma-menubar
```

Or package it first and run:

```bash
./scripts/package-app.sh
open "dist/Razer Chroma Status.app"
```

## HTTP API and web UI

Start the local server:

```bash
razer-chroma-status serve
```

Default URL:

```text
http://127.0.0.1:8765
```

Main API surface:

```http
GET  /api/status
GET  /api/presets
POST /api/set     {"color":"#300070","brightness":20}
POST /api/mark    {"name":"running"}
POST /api/breathe {"color":"#0048ff"}
POST /api/off
```

Example `curl` calls:

```bash
curl http://127.0.0.1:8765/api/status
curl -X POST http://127.0.0.1:8765/api/mark \
  -H 'content-type: application/json' \
  -d '{"name":"meeting"}'
curl -X POST http://127.0.0.1:8765/api/off
```

Potential use cases:

- show build/test state from shell scripts
- show CI/deploy state from local automation
- mark recording or meeting state
- expose a tiny local dashboard for quick manual control
- integrate with Shortcuts, launch agents, editor tasks, or local dev tooling

The server binds to `127.0.0.1` by default.

## Status presets

Built-in presets:

| Name | Color | Brightness | Meaning |
| --- | --- | ---: | --- |
| `on` | `#300070` | 20% | dim deep royal purple |
| `idle` | `#22004f` | 12% | very dim purple |
| `running` | `#0048ff` | 28% | blue, work in progress |
| `busy` | `#00a0ff` | 28% | cyan-blue, active/busy |
| `success` | `#00aa44` | 30% | green success |
| `failure` | `#cc0033` | 35% | red failure |
| `warning` | `#ff8c00` | 30% | amber warning |
| `recording` | `#ff0022` | 25% | red recording/mic |
| `meeting` | `#9a4dff` | 25% | purple meeting/focus |

## Project layout

```text
Package.swift
scripts/package-app.sh     Build .app bundle and CLI binary
scripts/package-dmg.sh     Build drag-and-drop DMG
scripts/package-pkg.sh     Build installer package
scripts/package-release.sh Build/test all release artifacts
Sources/
  RazerProtocol/           Report format, CRC, command builders
  RazerPresets/            Status preset definitions and parsing helpers
  RazerState/              Last-applied state persistence
  RazerUSB/                macOS HID/IOKit USB access
  razer-chroma-status/     CLI and local HTTP server
  razer-chroma-menubar/    SwiftUI menu bar app
Tests/
  RazerProtocolTests/
  RazerPresetsTests/
  RazerStateTests/
docs/protocol.md           Protocol notes and upstream credits
AGENTS.md                  Agent instructions
LICENSE                    MIT license
```

## Protocol notes

Protocol details and upstream credits are in [`docs/protocol.md`](docs/protocol.md). Swift tests keep byte-level protocol coverage for the report format and command builders.

## License

MIT. Do what you want with it.
