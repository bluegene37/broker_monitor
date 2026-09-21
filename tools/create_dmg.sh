#!/usr/bin/env bash
# tools/create_dmg.sh
# Packages Broker Monitor for macOS into a distributable .dmg disk image.
# Usage: ./tools/create_dmg.sh

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_RELEASE_NAME="Broker Monitor"
DMG_NAME="BrokerMonitor.dmg"
OUTPUT_DIR="$ROOT_DIR/build/macos"

# Find release app bundle (either "Broker Monitor.app" or "broker_monitor.app")
APP_PATH=""
for candidate in \
  "$OUTPUT_DIR/Build/Products/Release/Broker Monitor.app" \
  "$OUTPUT_DIR/Build/Products/Release/broker_monitor.app" \
  "$OUTPUT_DIR/Build/Products/Debug/Broker Monitor.app" \
  "$OUTPUT_DIR/Build/Products/Debug/broker_monitor.app"; do
  if [ -d "$candidate" ]; then
    APP_PATH="$candidate"
    break
  fi
done

if [ -z "$APP_PATH" ]; then
  echo "Error: App bundle not found in $OUTPUT_DIR/Build/Products/Release/"
  echo "Please build the macOS app first with:"
  echo "  flutter build macos --release"
  exit 1
fi

echo "==> Using application bundle: $APP_PATH"

STAGING_DIR="$(mktemp -d -t broker_monitor_dmg_XXXXXX)"
cleanup() {
  rm -rf "$STAGING_DIR"
}
trap cleanup EXIT

echo "==> Preparing DMG staging area..."
mkdir -p "$OUTPUT_DIR"
cp -R "$APP_PATH" "$STAGING_DIR/$APP_RELEASE_NAME.app"

# Create symlink to /Applications for standard drag-and-drop installation
ln -s /Applications "$STAGING_DIR/Applications"

FINAL_DMG="$OUTPUT_DIR/$DMG_NAME"
rm -f "$FINAL_DMG"

echo "==> Creating disk image $FINAL_DMG..."
hdiutil create \
  -volname "$APP_RELEASE_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$FINAL_DMG"

echo "==> Successfully created $FINAL_DMG"
