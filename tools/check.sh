#!/usr/bin/env bash
# Local gate for watt-home-status. Run it before committing an app change:
#
#   ./tools/check.sh
#
# 1. Repo rules: status.json parses as a JSON object, and no signing material
#    (keystore.properties, *.jks, *.keystore) is tracked.
# 2. Android unit tests and a debug build, with Kotlin compiler warnings as
#    errors (android/gradle.properties: watt.warningsAsErrors=true).
#
# Needs JDK 17+ and the Android SDK (ANDROID_HOME, or sdk.dir in
# android/local.properties). The debug build needs no signing key.
# WATT_CHECK_SKIP_ANDROID=1 runs only the repo rules.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

echo "== repo rules (status.json, signing material)"
failed=0
if command -v python3 >/dev/null 2>&1; then
  if ! python3 -c 'import json,sys; d=json.load(open("status.json", encoding="utf-8")); sys.exit(0 if isinstance(d, dict) else "status.json is not a JSON object")'; then
    echo "check: FAIL status.json does not parse as a JSON object" >&2
    failed=1
  fi
else
  echo "check: NOTE python3 not found; status.json not validated" >&2
fi
secrets="$(git ls-files | grep -E '(^|/)keystore\.properties$|\.(jks|keystore)$' || true)"
if [ -n "$secrets" ]; then
  echo "check: FAIL signing material is tracked:" >&2
  echo "$secrets" >&2
  failed=1
fi
[ "$failed" -eq 0 ] || exit 1
echo "repo rules: ok"

if [ "${WATT_CHECK_SKIP_ANDROID:-0}" = "1" ]; then
  echo "check: Android build skipped (WATT_CHECK_SKIP_ANDROID=1)"
  exit 0
fi

if [ -z "${ANDROID_HOME:-}" ] && [ -z "${ANDROID_SDK_ROOT:-}" ] && [ ! -f android/local.properties ]; then
  echo "check: FAIL Android SDK not found. Set ANDROID_HOME, or write sdk.dir in android/local.properties." >&2
  exit 1
fi

echo "== ./gradlew testDebugUnitTest assembleDebug (Kotlin warnings as errors)"
cd android
./gradlew testDebugUnitTest assembleDebug --console=plain
echo "check: ok"
