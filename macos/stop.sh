#!/usr/bin/env bash
set -euo pipefail

pkill -x AntigravitySeasonsOverlay >/dev/null 2>&1 || true
echo "Stopped AntigravitySeasonsOverlay."
