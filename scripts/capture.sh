#!/bin/bash
# Rebuild Receiptly, install on the booted sim, launch (optionally with demo
# data), wait, and capture a screenshot.
#
# Usage: ./scripts/capture.sh <output.png> [--seed] [--dark]
set -euo pipefail

DEVICE="9CD022E7-8D61-4B78-A4EC-5E6D66EEF156"
BUNDLE="com.baha.Receiptly"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/DerivedData/Build/Products/Debug-iphonesimulator/Receiptly.app"

OUT="${1:?output path required}"
SEED=""
APPEARANCE="light"
RESET="no"
for arg in "${@:2}"; do
  case "$arg" in
    --seed) SEED="$SEED -seedDemoData YES" ;;
    --addform) SEED="$SEED -showAddForm YES" ;;
    --exportoptions) SEED="$SEED -showExportOptions YES" ;;
    --dark) APPEARANCE="dark" ;;
    --reset) RESET="yes" ;;
  esac
done

xcrun simctl ui "$DEVICE" appearance "$APPEARANCE" >/dev/null 2>&1 || true
xcrun simctl terminate "$DEVICE" "$BUNDLE" >/dev/null 2>&1 || true
# Uninstall to clear the persisted Core Data store (for a true empty state).
if [ "$RESET" = "yes" ]; then
  xcrun simctl uninstall "$DEVICE" "$BUNDLE" >/dev/null 2>&1 || true
fi
xcrun simctl install "$DEVICE" "$APP"
# shellcheck disable=SC2086
xcrun simctl launch "$DEVICE" "$BUNDLE" $SEED >/dev/null
sleep 3
xcrun simctl io "$DEVICE" screenshot "$OUT"
echo "Captured $OUT (appearance=$APPEARANCE seed=${SEED:-none})"
