#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

# 1. Ensure debug.keystore is present from debug.keystore.base64 (or generate fallback)
if [ ! -f debug.keystore ]; then
  if [ -f debug.keystore.base64 ]; then
    base64 --decode debug.keystore.base64 > debug.keystore
  else
    keytool -genkeypair -v -keystore debug.keystore \
      -storepass android -alias androiddebugkey -keypass android \
      -keyalg RSA -keysize 2048 -validity 10000 \
      -dname "CN=Android Debug,O=Android,C=US"
  fi
fi

# 2. Ensure gradlew is executable
if [ -f gradlew ]; then
  chmod +x gradlew
fi

# 3. Auto-detect Android SDK if ANDROID_HOME / ANDROID_SDK_ROOT is not exported
if [ -z "${ANDROID_SDK_ROOT:-}" ] && [ -n "${ANDROID_HOME:-}" ]; then
  export ANDROID_SDK_ROOT="$ANDROID_HOME"
elif [ -z "${ANDROID_SDK_ROOT:-}" ]; then
  for candidate in \
    "$HOME/Android/Sdk" \
    "$HOME/Library/Android/sdk" \
    "/usr/local/lib/android/sdk" \
    "/opt/android-sdk"; do
    if [ -d "$candidate" ]; then
      export ANDROID_SDK_ROOT="$candidate"
      export ANDROID_HOME="$candidate"
      break
    fi
  done
fi

if [ -z "${ANDROID_SDK_ROOT:-}" ]; then
  echo "ERROR: Android SDK not found. Install Android SDK or set ANDROID_SDK_ROOT, or push to GitHub to build automatically."
  exit 1
fi

# 4. Build Debug APK cleanly
./gradlew :app:assembleDebug --no-daemon

APK_SRC="app/build/outputs/apk/debug/app-debug.apk"
APK_OUT="Android-Guard.apk"

if [ ! -f "$APK_SRC" ]; then
  echo "ERROR: Expected APK not found at $APK_SRC"
  exit 1
fi

cp -f "$APK_SRC" "$APK_OUT"
echo "SUCCESS: Ready-to-install APK generated at: $ROOT_DIR/$APK_OUT"
