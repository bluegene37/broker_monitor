#!/usr/bin/env bash
set -euo pipefail

# Gene - Dec, 8, 2026: Sign Broker Monitor.app with Developer ID and hardened runtime for Gatekeeper and notarization.
# Usage:
#   MACOS_SIGN_IDENTITY="Developer ID Application: <Your Name> (<TEAM_ID>)" \
#     scripts/sign_macos_app.sh [path/to/Broker Monitor.app]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

APP="${1:-build/macos/Build/Products/Release/Broker Monitor.app}"
KEYCHAIN="${MACOS_SIGN_KEYCHAIN:-}"
ENTITLEMENTS="macos/Runner/Release.entitlements"

IDENTITY="${MACOS_SIGN_IDENTITY:-${CODESIGN_IDENTITY:-}}"
IS_DEVELOPER_ID=0
if [[ "$IDENTITY" == *"Developer ID"* ]] || [ "${MACOS_REQUIRE_SIGNED:-0}" = "1" ]; then
  IS_DEVELOPER_ID=1
fi

if [ -z "$IDENTITY" ] && [ "${ALLOW_AD_HOC:-0}" != "1" ]; then
  if [ -n "$KEYCHAIN" ]; then
    IDENTITY="$(security find-identity -v -p codesigning "$KEYCHAIN" 2>/dev/null | awk '/Developer ID Application:/ {print $2; exit}' || true)"
  else
    IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | awk '/Developer ID Application:/ {print $2; exit}' || true)"
  fi
  if [ -n "$IDENTITY" ]; then
    IS_DEVELOPER_ID=1
  fi
fi

if [ -z "$IDENTITY" ]; then
  if [ "${MACOS_REQUIRE_SIGNED:-0}" = "1" ]; then
    echo "Error: MACOS_REQUIRE_SIGNED=1 but no Developer ID Application identity was found." >&2
    exit 1
  fi
  echo "==> No Developer ID Application identity configured; leaving ad-hoc signature." >&2
  exit 0
fi

if [ ! -d "$APP" ]; then
  echo "Error: $APP not found" >&2
  exit 1
fi
if [ ! -f "$ENTITLEMENTS" ]; then
  echo "Error: $ENTITLEMENTS not found" >&2
  exit 1
fi

if [ "${MACOS_SIGN_TIMESTAMP:-}" = "1" ]; then
  TIMESTAMP_FLAG="--timestamp"
elif [ "${MACOS_SIGN_TIMESTAMP:-}" = "0" ]; then
  TIMESTAMP_FLAG="--timestamp=none"
elif [ "$IS_DEVELOPER_ID" -eq 1 ]; then
  TIMESTAMP_FLAG="--timestamp"
else
  TIMESTAMP_FLAG="--timestamp=none"
fi

CODESIGN_ARGS=(--force --options runtime "$TIMESTAMP_FLAG")
if [ -n "$KEYCHAIN" ]; then
  CODESIGN_ARGS+=(--keychain "$KEYCHAIN")
fi
CODESIGN_ARGS+=(--sign "$IDENTITY")

echo "==> Stripping extended attributes from $APP..."
xattr -cr "$APP"

echo "==> Signing nested code in $APP..."
NESTED_DIRS=()
for subdir in Frameworks PlugIns XPCServices Helpers; do
  if [ -d "$APP/Contents/$subdir" ]; then
    NESTED_DIRS+=("$APP/Contents/$subdir")
  fi
done
if [ "${#NESTED_DIRS[@]}" -gt 0 ]; then
  find "${NESTED_DIRS[@]}" -depth \
    \( -name '*.framework' -o -name '*.dylib' -o -name '*.so' -o -name '*.bundle' -o -name '*.xpc' -o -name '*.app' \) \
    -print0 |
    while IFS= read -r -d '' nested; do
      codesign "${CODESIGN_ARGS[@]}" "$nested"
    done
fi

echo "==> Signing $APP..."
codesign "${CODESIGN_ARGS[@]}" --entitlements "$ENTITLEMENTS" "$APP"

echo "==> Verifying signature..."
codesign --verify --deep --strict --verbose=2 "$APP"

DESIGNATED_REQ="$(codesign -d -r- "$APP" 2>&1)"
printf '%s\n' "$DESIGNATED_REQ" | sed -n 's/^designated => /    requirement: /p'
if printf '%s\n' "$DESIGNATED_REQ" | grep -q "cdhash"; then
  echo "Error: $APP designated requirement is bound to cdhash; updates will not preserve identity." >&2
  exit 1
fi
if [ "$IS_DEVELOPER_ID" -eq 1 ] && ! printf '%s\n' "$DESIGNATED_REQ" | grep -q "subject.OU"; then
  echo "Error: Developer ID signed $APP is missing subject.OU in its designated requirement." >&2
  exit 1
fi

if [ "$TIMESTAMP_FLAG" = "--timestamp" ]; then
  if codesign -d --entitlements - --xml "$APP" 2>/dev/null | grep -q "com.apple.security.get-task-allow"; then
    echo "Error: signed app still contains com.apple.security.get-task-allow." >&2
    exit 1
  fi
fi
