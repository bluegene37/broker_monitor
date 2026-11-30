#!/usr/bin/env bash
# Gene - Nov, 24, 2026: Build macOS Release app, create BrokerMonitor.dmg installer, and replace/relaunch /Applications/Broker Monitor.app.
# Usage: ./tools/build_and_install_macos.sh

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="Broker Monitor"
RELEASE_APP="$ROOT_DIR/build/macos/Build/Products/Release/$APP_NAME.app"
DEST_APP="/Applications/$APP_NAME.app"

cd "$ROOT_DIR"

# Gene - Nov, 30, 2026: Clear stale Release app bundle before building so incremental Dart-only builds always re-sign the outer .app against the fresh App.framework.
if [ -d "$RELEASE_APP" ]; then
  echo "==> Removing previous Release app bundle for clean codesign..."
  rm -rf "$RELEASE_APP"
fi

echo "==> Building macOS Release app..."
flutter build macos --release

if [ ! -d "$RELEASE_APP" ]; then
  echo "Error: Release app bundle not found at $RELEASE_APP"
  exit 1
fi

# Gene - Nov, 30, 2026: Verify the Release bundle signature before packaging BrokerMonitor.dmg.
echo "==> Verifying Release app signature..."
codesign --verify --deep --strict "$RELEASE_APP"

echo "==> Creating DMG installer..."
"$ROOT_DIR/tools/create_dmg.sh"

echo "==> Stopping running $APP_NAME (if any)..."
osascript -e "tell application \"$APP_NAME\" to quit" 2>/dev/null || true
sleep 2
if pgrep -x "$APP_NAME" >/dev/null; then
  pkill -x "$APP_NAME" || true
  sleep 1
fi

echo "==> Replacing $DEST_APP..."
rm -rf "$DEST_APP"
ditto "$RELEASE_APP" "$DEST_APP"
codesign --verify --deep --strict "$DEST_APP"

echo "==> Relaunching $DEST_APP..."
open "$DEST_APP"

echo "==> Done. Installer: $ROOT_DIR/build/macos/BrokerMonitor.dmg"
