#!/usr/bin/env bash
#
# Generates ios/Flutter/Secrets.xcconfig from the repo-root .env so the iOS
# build can inject the Google Maps key without committing it to source control.
#
# Run this once after setting GOOGLE_MAPS_API_KEY in .env, and again whenever
# the key changes:
#
#   ./tool/gen_ios_secrets.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV_FILE="$ROOT/.env"
OUT="$ROOT/ios/Flutter/Secrets.xcconfig"

if [ ! -f "$ENV_FILE" ]; then
  echo "error: no .env found at $ENV_FILE" >&2
  echo "       create it with: GOOGLE_MAPS_API_KEY=your_ios_key" >&2
  exit 1
fi

KEY="$(grep -E '^GOOGLE_MAPS_API_KEY=' "$ENV_FILE" | head -n1 | cut -d '=' -f2- | tr -d '"' | tr -d "'" | xargs)"

if [ -z "$KEY" ]; then
  echo "error: GOOGLE_MAPS_API_KEY is empty or missing in $ENV_FILE" >&2
  exit 1
fi

cat > "$OUT" <<EOF
// GENERATED from .env by tool/gen_ios_secrets.sh — DO NOT COMMIT.
GMS_API_KEY = $KEY
EOF

echo "Wrote $OUT (GMS_API_KEY set from .env)"
