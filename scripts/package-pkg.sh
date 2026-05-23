#!/usr/bin/env bash
set -euo pipefail
export COPYFILE_DISABLE=1

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_NAME="Razer Chroma Status"
APP_DIR="$DIST_DIR/$APP_NAME.app"
CLI_PRODUCT="razer-chroma-status"
VERSION="0.1.0"
IDENTIFIER="com.brennan.razer-chroma-status"
PKG_PATH="$DIST_DIR/Razer-Chroma-Status-$VERSION.pkg"
PAYLOAD_DIR="$DIST_DIR/pkg-payload"
COMPONENT_PLIST="$DIST_DIR/pkg-components.plist"

cd "$ROOT_DIR"

if [[ "${SKIP_BUILD:-0}" != "1" ]]; then
  "$ROOT_DIR/scripts/package-app.sh" >/dev/null
fi

if [[ ! -d "$APP_DIR" || ! -x "$DIST_DIR/$CLI_PRODUCT" ]]; then
  echo "Missing packaged app or CLI in $DIST_DIR" >&2
  echo "Run scripts/package-app.sh first, or run without SKIP_BUILD=1." >&2
  exit 1
fi

rm -rf "$PAYLOAD_DIR" "$PKG_PATH" "$COMPONENT_PLIST"
mkdir -p "$PAYLOAD_DIR/Applications" "$PAYLOAD_DIR/usr/local/bin"

ditto --norsrc "$APP_DIR" "$PAYLOAD_DIR/Applications/$APP_NAME.app"
install -m 0755 "$DIST_DIR/$CLI_PRODUCT" "$PAYLOAD_DIR/usr/local/bin/$CLI_PRODUCT"
if command -v xattr >/dev/null 2>&1; then
  xattr -cr "$PAYLOAD_DIR" || true
fi
if command -v dot_clean >/dev/null 2>&1; then
  dot_clean -m "$PAYLOAD_DIR" || true
fi
find "$PAYLOAD_DIR" -name '._*' -delete

cat > "$COMPONENT_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<array>
  <dict>
    <key>RootRelativeBundlePath</key>
    <string>Applications/$APP_NAME.app</string>
    <key>BundleIsRelocatable</key>
    <false/>
    <key>BundleIsVersionChecked</key>
    <false/>
    <key>BundleHasStrictIdentifier</key>
    <true/>
    <key>BundleOverwriteAction</key>
    <string>upgrade</string>
  </dict>
</array>
</plist>
PLIST

pkgbuild \
  --root "$PAYLOAD_DIR" \
  --component-plist "$COMPONENT_PLIST" \
  --identifier "$IDENTIFIER" \
  --version "$VERSION" \
  --install-location / \
  --ownership recommended \
  --filter '/\._[^/]*$' \
  --filter '\.DS_Store$' \
  "$PKG_PATH" >/dev/null

rm -rf "$PAYLOAD_DIR" "$COMPONENT_PLIST"

cat <<EOF
Created installer package:
  $PKG_PATH

Installs:
  /Applications/$APP_NAME.app
  /usr/local/bin/$CLI_PRODUCT

Note: this package is not Developer ID signed or notarized.
EOF
