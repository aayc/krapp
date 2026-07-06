#!/usr/bin/env bash
#
# Runs Krapp in DEMO MODE on an iOS Simulator: seeded in-memory data, no
# Firebase, no credentials required. Great for inspecting the UI locally.
#
#   ./tool/run_demo.sh            # hot-reload dev session (Ctrl-C to stop)
#   ./tool/run_demo.sh --install  # build + install + launch (non-interactive)
#
# The Google Maps tiles need a valid GOOGLE_MAPS_API_KEY in .env (run
# ./tool/gen_ios_secrets.sh once); without it the map is grey but the rest of
# the UI works.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
export PATH="$HOME/development/flutter/bin:$PATH"

SIM_NAME="${SIM_NAME:-iPhone 16 Pro}"

# Ensure a simulator is booted.
xcrun simctl boot "$SIM_NAME" 2>/dev/null || true
open -a Simulator || true

if [[ "${1:-}" == "--install" ]]; then
  flutter build ios --simulator --debug --dart-define=DEMO_MODE=true
  APP="build/ios/iphonesimulator/Runner.app"
  xcrun simctl install booted "$APP"
  xcrun simctl launch booted com.krapp.krapp
  echo "Launched Krapp (demo) on $SIM_NAME."
else
  flutter run --dart-define=DEMO_MODE=true
fi
