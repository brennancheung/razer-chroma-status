#!/usr/bin/env bash
set -euo pipefail
export COPYFILE_DISABLE=1

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_NAME="Razer Chroma Status"
APP_DIR="$DIST_DIR/$APP_NAME.app"
VERSION="0.1.0"
DMG_NAME="Razer-Chroma-Status-$VERSION.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"
VOL_NAME="Razer Chroma Status"
TMP_DMG="$DIST_DIR/.tmp-$DMG_NAME"
MOUNT_DIR="$(mktemp -d /tmp/razer-chroma-status-dmg.XXXXXX)"
ATTACHED=0

cleanup() {
  if [[ "$ATTACHED" == "1" ]]; then
    hdiutil detach "$MOUNT_DIR" -quiet || true
  fi
  rm -rf "$MOUNT_DIR"
  rm -f "$TMP_DMG"
}
trap cleanup EXIT

cd "$ROOT_DIR"

if [[ "${SKIP_BUILD:-0}" != "1" ]]; then
  "$ROOT_DIR/scripts/package-app.sh" >/dev/null
fi

if [[ ! -d "$APP_DIR" ]]; then
  echo "Missing app bundle: $APP_DIR" >&2
  echo "Run scripts/package-app.sh first, or run without SKIP_BUILD=1." >&2
  exit 1
fi

rm -f "$DMG_PATH" "$TMP_DMG"

hdiutil create \
  -size 200m \
  -fs HFS+ \
  -volname "$VOL_NAME" \
  "$TMP_DMG" >/dev/null

hdiutil attach "$TMP_DMG" -mountpoint "$MOUNT_DIR" -nobrowse -quiet
ATTACHED=1

ditto --norsrc "$APP_DIR" "$MOUNT_DIR/$APP_NAME.app"
ln -s /Applications "$MOUNT_DIR/Applications"
cat > "$MOUNT_DIR/README.txt" <<EOF
Razer Chroma Status

Drag "Razer Chroma Status.app" into Applications, then open it from there.

If macOS says the app cannot be opened because it is from an unidentified developer,
right-click the app and choose Open, or build/sign/notarize your own copy.

For CLI installation, use the .pkg installer or build from source.
EOF

hdiutil detach "$MOUNT_DIR" -quiet
ATTACHED=0

hdiutil convert "$TMP_DMG" -format UDZO -imagekey zlib-level=9 -o "$DMG_PATH" >/dev/null
rm -f "$TMP_DMG"

cat <<EOF
Created drag-and-drop DMG:
  $DMG_PATH

Users can open it and drag "$APP_NAME.app" to Applications.
EOF
