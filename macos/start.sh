#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_BUNDLE="$ROOT_DIR/dist/AntigravitySeasonsOverlay.app"

if [ ! -d "$APP_BUNDLE" ]; then
  "$ROOT_DIR/build.sh"
fi

open "$APP_BUNDLE"
