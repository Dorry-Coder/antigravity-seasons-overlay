#!/usr/bin/env bash
set -euo pipefail

LAUNCHER_APP="$HOME/Applications/Antigravity (四季特效).app"
if [ -d "$LAUNCHER_APP" ]; then
  rm -rf "$LAUNCHER_APP"
  echo "已移除启动器: $LAUNCHER_APP"
else
  echo "未发现启动器: $LAUNCHER_APP"
fi
