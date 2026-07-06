#!/usr/bin/env bash
#
# Captures a screenshot of the currently booted iOS Simulator into build/screenshots/.
# Useful for quickly inspecting the running app.
#
#   ./tool/screenshot.sh                 # timestamped filename
#   ./tool/screenshot.sh map.png         # custom filename
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="$ROOT/build/screenshots"
mkdir -p "$OUT_DIR"

NAME="${1:-shot-$(date +%Y%m%d-%H%M%S).png}"
OUT="$OUT_DIR/$NAME"

xcrun simctl io booted screenshot "$OUT"
echo "Saved $OUT"
