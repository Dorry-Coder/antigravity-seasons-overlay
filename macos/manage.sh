#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="$ROOT_DIR/src"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/AntigravitySeasonsOverlay.app"
MACOS_DIR="$APP_BUNDLE/Contents/MacOS"
RES_DIR="$APP_BUNDLE/Contents/Resources"
BIN_OUT="$MACOS_DIR/AntigravitySeasonsOverlay"
LAUNCHER_APP="$HOME/Applications/Antigravity (四季特效).app"
TEST_TMP_DIR=""

cleanup_test_dir() {
  if [ -n "${TEST_TMP_DIR:-}" ] && [ -d "$TEST_TMP_DIR" ]; then
    rm -rf "$TEST_TMP_DIR"
  fi
}

xml_escape() {
  local s="$1"
  s="${s//&/&amp;}"
  s="${s//</&lt;}"
  s="${s//>/&gt;}"
  s="${s//\"/&quot;}"
  s="${s//\'/&apos;}"
  printf '%s' "$s"
}

do_build() {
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
}

do_start() {
  if [ ! -x "$BIN_OUT" ]; then
    do_build
  fi
  open "$APP_BUNDLE"
}

do_stop() {
  pkill -x AntigravitySeasonsOverlay >/dev/null 2>&1 || true
  echo "Stopped AntigravitySeasonsOverlay."
}

do_install() {
  if [ ! -x "$BIN_OUT" ]; then
    do_build
  fi

  local agy_app=""
  if [ $# -ge 1 ] && [ -d "$1" ]; then
    agy_app="$1"
  else
    for candidate in "/Applications/Antigravity.app" "$HOME/Applications/Antigravity.app"; do
      if [ -d "$candidate" ]; then
        agy_app="$candidate"
        break
      fi
    done
  fi

  if [ -z "$agy_app" ]; then
    echo "未在 /Applications 或 ~/Applications 找到 Antigravity.app。"
    echo "可手动传入路径: $0 install /path/to/Antigravity.app"
    exit 1
  fi

  local l_macos="$LAUNCHER_APP/Contents/MacOS"
  local l_res="$LAUNCHER_APP/Contents/Resources"
  mkdir -p "$l_macos" "$l_res"

  {
    printf '#!/usr/bin/env bash\n'
    printf 'exec %q --launch-agy=%q "$@"\n' "$BIN_OUT" "$agy_app"
  } > "$l_macos/launch"
  chmod +x "$l_macos/launch"

  local icon_xml=""
  if [ -d "$agy_app/Contents/Resources" ]; then
    local icns_path
    icns_path="$(find "$agy_app/Contents/Resources" -maxdepth 1 -name '*.icns' | head -n 1 || true)"
    if [ -n "$icns_path" ]; then
      local icns_name
      local escaped_icns_name
      icns_name="$(basename "$icns_path")"
      cp "$icns_path" "$l_res/$icns_name"
      escaped_icns_name="$(xml_escape "$icns_name")"
      icon_xml="<key>CFBundleIconFile</key><string>${escaped_icns_name}</string>"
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
  ${icon_xml}
</dict>
</plist>
EOF

  echo "已创建伴侣启动器: $LAUNCHER_APP"
  echo "以后打开「Antigravity (四季特效)」，即可随 AGY 同启同退！"
}

do_uninstall() {
  if [ -d "$LAUNCHER_APP" ]; then
    rm -rf "$LAUNCHER_APP"
    echo "已移除启动器: $LAUNCHER_APP"
  else
    echo "未发现启动器: $LAUNCHER_APP"
  fi
}

do_test() {
  do_build
  TEST_TMP_DIR="$(mktemp -d)"
  trap cleanup_test_dir EXIT
  "$BIN_OUT" --self-test="$TEST_TMP_DIR/self_test.log"
  cat "$TEST_TMP_DIR/self_test.log"
  "$BIN_OUT" --render-smoke="$TEST_TMP_DIR/smoke"
  cat "$TEST_TMP_DIR/smoke/smoke.log"
  ls -lh "$TEST_TMP_DIR/smoke"
}

cmd="${1:-start}"
shift || true

case "$cmd" in
  build) do_build ;;
  start) do_start ;;
  stop) do_stop ;;
  install) do_install "$@" ;;
  uninstall) do_uninstall ;;
  test) do_test ;;
  *)
    echo "Usage: $0 {build|start|stop|install [Antigravity.app]|uninstall|test}"
    exit 1
    ;;
esac
