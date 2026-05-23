#!/usr/bin/env bash
set -euo pipefail
export COPYFILE_DISABLE=1

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_NAME="Razer Chroma Status"
APP_DIR="$DIST_DIR/$APP_NAME.app"
MENU_PRODUCT="razer-chroma-menubar"
CLI_PRODUCT="razer-chroma-status"
BUNDLE_ID="com.brennan.razer-chroma-status"
VERSION="0.1.0"

cd "$ROOT_DIR"

swift build -c release --product "$MENU_PRODUCT"
swift build -c release --product "$CLI_PRODUCT"
BIN_DIR="$(swift build -c release --show-bin-path)"

if [[ -e "$APP_DIR" && ! -w "$APP_DIR" ]]; then
  cat >&2 <<EOF
Cannot replace existing app bundle because it is not writable:
  $APP_DIR

This can happen if an older broken installer wrote into dist/ as root.
Fix it with:
  sudo rm -rf "$DIST_DIR"

Then rerun this script.
EOF
  exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$DIST_DIR"

cp "$BIN_DIR/$MENU_PRODUCT" "$APP_DIR/Contents/MacOS/$MENU_PRODUCT"
cp "$BIN_DIR/$CLI_PRODUCT" "$DIST_DIR/$CLI_PRODUCT"
chmod 0755 "$APP_DIR/Contents/MacOS/$MENU_PRODUCT" "$DIST_DIR/$CLI_PRODUCT"

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleDisplayName</key>
  <string>$APP_NAME</string>
  <key>CFBundleExecutable</key>
  <string>$MENU_PRODUCT</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>$VERSION</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>13.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST

if command -v codesign >/dev/null 2>&1; then
  codesign --force --sign - "$APP_DIR" >/dev/null
fi

cat <<EOF
Packaged:
  $APP_DIR
  $DIST_DIR/$CLI_PRODUCT

Run the app:
  open "$APP_DIR"

Install the CLI, for example:
  install -m 0755 "$DIST_DIR/$CLI_PRODUCT" /usr/local/bin/$CLI_PRODUCT

Note: this creates a local ad-hoc signed app bundle, not a notarized public release.
EOF
