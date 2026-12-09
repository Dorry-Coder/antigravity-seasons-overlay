#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
OVERLAY_APP="$ROOT_DIR/dist/AntigravitySeasonsOverlay.app"
OVERLAY_BIN="$OVERLAY_APP/Contents/MacOS/AntigravitySeasonsOverlay"

if [ ! -x "$OVERLAY_BIN" ]; then
  "$ROOT_DIR/build.sh"
fi

AGY_APP=""
for candidate in "/Applications/Antigravity.app" "$HOME/Applications/Antigravity.app"; do
  if [ -d "$candidate" ]; then
    AGY_APP="$candidate"
    break
  fi
done

if [ -z "$AGY_APP" ]; then
  echo "未在 /Applications 或 ~/Applications 找到 Antigravity.app。"
  echo "请将 Antigravity.app 的路径作为参数传入，例如:"
  echo "  $0 /path/to/Antigravity.app"
  exit 1
fi

if [ $# -ge 1 ] && [ -d "$1" ]; then
  AGY_APP="$1"
fi

LAUNCHER_APP="$HOME/Applications/Antigravity (四季特效).app"
LAUNCHER_MACOS="$LAUNCHER_APP/Contents/MacOS"
LAUNCHER_RES="$LAUNCHER_APP/Contents/Resources"
mkdir -p "$LAUNCHER_MACOS" "$LAUNCHER_RES"

cat > "$LAUNCHER_MACOS/launch" <<EOF
#!/usr/bin/env bash
exec "$OVERLAY_BIN" --launch-agy="$AGY_APP" "\$@"
EOF
chmod +x "$LAUNCHER_MACOS/launch"

ICON_KEY_XML=""
if [ -d "$AGY_APP/Contents/Resources" ]; then
  ICNS_PATH="$(find "$AGY_APP/Contents/Resources" -maxdepth 1 -name '*.icns' | head -n 1 || true)"
  if [ -n "$ICNS_PATH" ]; then
    ICNS_NAME="$(basename "$ICNS_PATH")"
    cp "$ICNS_PATH" "$LAUNCHER_RES/$ICNS_NAME"
    ICON_KEY_XML="<key>CFBundleIconFile</key><string>${ICNS_NAME}</string>"
  fi
fi

cat > "$LAUNCHER_APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>Antigravity (四季特效)</string>
  <key>CFBundleDisplayName</key>
  <string>Antigravity (四季特效)</string>
  <key>CFBundleIdentifier</key>
  <string>com.dorry.antigravity-seasons-launcher</string>
  <key>CFBundleVersion</key>
  <string>0.2.0</string>
  <key>CFBundleExecutable</key>
  <string>launch</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>LSUIElement</key>
  <true/>
  ${ICON_KEY_XML}
</dict>
</plist>
EOF

echo "已创建伴侣启动器: $LAUNCHER_APP"
echo "以后从聚焦搜索 / 启动台 / ~/Applications 打开「Antigravity (四季特效)」，即可自动同步启动 AGY 与四季特效！"
