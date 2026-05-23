#!/usr/bin/env bash
set -euo pipefail
export COPYFILE_DISABLE=1

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"

cd "$ROOT_DIR"

swift test
"$ROOT_DIR/scripts/package-app.sh"
SKIP_BUILD=1 "$ROOT_DIR/scripts/package-dmg.sh"
SKIP_BUILD=1 "$ROOT_DIR/scripts/package-pkg.sh"

cat <<EOF

Release artifacts are in:
  $DIST_DIR

Recommended for users:
  - Drag-and-drop app: dist/Razer-Chroma-Status-0.1.0.dmg
  - Installer app + CLI: dist/Razer-Chroma-Status-0.1.0.pkg
  - Raw app bundle: dist/Razer Chroma Status.app
  - Raw CLI: dist/razer-chroma-status
EOF
