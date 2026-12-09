#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="$ROOT_DIR/src"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/AntigravitySeasonsOverlay.app"
MACOS_DIR="$APP_BUNDLE/Contents/MacOS"
RES_DIR="$APP_BUNDLE/Contents/Resources"
BIN_OUT="$MACOS_DIR/AntigravitySeasonsOverlay"

if ! command -v swiftc >/dev/null 2>&1; then
  echo "未检测到 swiftc。请先在终端运行: xcode-select --install"
  exit 1
fi

mkdir -p "$MACOS_DIR" "$RES_DIR"

swiftc \
  -O \
  -swift-version 5 \
  -framework AppKit \
  -framework CoreGraphics \
  -framework QuartzCore \
  -framework Foundation \
  "$SRC_DIR"/*.swift \
  -o "$BIN_OUT"

cat > "$APP_BUNDLE/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>AntigravitySeasonsOverlay</string>
  <key>CFBundleDisplayName</key>
  <string>AGY 四季特效</string>
  <key>CFBundleIdentifier</key>
  <string>com.dorry.antigravity-seasons-overlay</string>
  <key>CFBundleVersion</key>
  <string>0.2.0</string>
  <key>CFBundleShortVersionString</key>
  <string>0.2.0</string>
  <key>CFBundleExecutable</key>
  <string>AntigravitySeasonsOverlay</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>LSMinimumSystemVersion</key>
  <string>12.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

chmod +x "$BIN_OUT"
echo "Built: $APP_BUNDLE"
