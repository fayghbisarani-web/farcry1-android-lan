#!/usr/bin/env bash
# Linux/GitHub Actions debug APK builder for Godot 4.8. Network and SDK required.
set -euo pipefail
cd "$(dirname "$0")/.."
SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
JAVA="${JAVA_HOME:-}"
if [[ -z "$SDK" || -z "$JAVA" ]]; then
  echo "Set ANDROID_SDK_ROOT and JAVA_HOME (JDK 17) first." >&2
  exit 2
fi
if ! command -v sdkmanager >/dev/null; then
  SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"
else
  SDKMANAGER="$(command -v sdkmanager)"
fi
test -x "$SDKMANAGER"
# Official prebuilt-template requirements.
set +o pipefail
yes | "$SDKMANAGER" --sdk_root="$SDK" --licenses >/dev/null
license_result=$?
set -o pipefail
test "$license_result" -eq 0
"$SDKMANAGER" --sdk_root="$SDK" "platform-tools" "build-tools;36.1.0" "platforms;android-36"
TEMP="$(mktemp -d)"
trap 'rm -rf "$TEMP"' EXIT
RELEASE="https://github.com/godotengine/godot-builds/releases/download/4.8-stable"
curl -fL --retry 3 "$RELEASE/Godot_v4.8-stable_linux.x86_64.zip" -o "$TEMP/godot.zip"
echo "df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893  $TEMP/godot.zip" | sha256sum -c -
unzip -q "$TEMP/godot.zip" -d "$TEMP"
GODOT="$TEMP/Godot_v4.8-stable_linux.x86_64"
chmod +x "$GODOT"
curl -fL --retry 3 "$RELEASE/Godot_v4.8-stable_export_templates.tpz" -o "$TEMP/templates.tpz"
echo "b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78  $TEMP/templates.tpz" | sha256sum -c -
# Use isolated config directories so no personal editor settings are modified.
export XDG_DATA_HOME="$TEMP/data"
export XDG_CONFIG_HOME="$TEMP/config"
TPL="$XDG_DATA_HOME/godot/export_templates/4.8.stable"
mkdir -p "$TPL" "$XDG_CONFIG_HOME/godot" build
unzip -j -q "$TEMP/templates.tpz" templates/android_debug.apk templates/android_release.apk -d "$TPL"
# Optional reusable debug keystore supplied LOCALLY. Do not commit any signing key.
KEY="${DEBUG_KEYSTORE_PATH:-$TEMP/debug.keystore}"
if [[ ! -f "$KEY" ]]; then
  "$JAVA/bin/keytool" -genkeypair -v -keystore "$KEY" -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Android Debug,O=Android,C=US'
fi
cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.8.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA"
export/android/android_sdk_path = "$SDK"
export/android/debug_keystore = "$KEY"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
SETTINGS
"$GODOT" --headless --path . --editor --import --quit
"$GODOT" --headless --path . --script tests/smoke.gd -- offline
"$GODOT" --headless --path . --fixed-fps 60 --script tests/operation.gd
"$GODOT" --headless --path . --fixed-fps 60 --script tests/gear.gd
"$GODOT" --headless --path . --fixed-fps 60 --script tests/front.gd
"$GODOT" --headless --path . --fixed-fps 60 --script tests/field.gd
"$GODOT" --headless --path . --fixed-fps 60 --script tests/scouts.gd
GODOT="$GODOT" bash tests/run_discovery.sh
GODOT="$GODOT" PORT=27901 MODE=0 MAP=green_refuge bash tests/run_lan.sh
GODOT="$GODOT" PORT=27902 MODE=1 MAP=tidal_watch bash tests/run_lan.sh
GODOT="$GODOT" PORT=27903 MODE=2 MAP=relay_cay bash tests/run_lan.sh
"$GODOT" --headless --path . --export-debug Android build/VerdantFrontier-debug.apk
test -s build/VerdantFrontier-debug.apk
"$SDK/build-tools/36.1.0/apksigner" verify --verbose build/VerdantFrontier-debug.apk
"$SDK/build-tools/36.1.0/aapt" dump badging build/VerdantFrontier-debug.apk | head -15 || true
"$SDK/build-tools/36.1.0/aapt" dump permissions build/VerdantFrontier-debug.apk
sha256sum build/VerdantFrontier-debug.apk > build/VerdantFrontier-debug.apk.sha256
sha256sum -c build/VerdantFrontier-debug.apk.sha256
if command -v xvfb-run >/dev/null && command -v xauth >/dev/null; then
  LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a "$GODOT" --audio-driver Dummy --path . --resolution 1152x648 --fixed-fps 60 --script tests/render.gd
fi
