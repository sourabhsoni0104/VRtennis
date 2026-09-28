#!/usr/bin/env bash
set -euo pipefail

project_dir="$(cd "$(dirname "$0")/.." && pwd)"
apk_path="$project_dir/builds/CourtSide-Quest-debug.apk"

if command -v adb >/dev/null 2>&1; then
	adb_command="$(command -v adb)"
else
	adb_command="$HOME/Library/Android/sdk/platform-tools/adb"
fi

if [[ ! -x "$adb_command" ]]; then
	echo "ADB was not found. Open Android Studio once and install Android SDK Platform-Tools."
	exit 1
fi

if [[ ! -f "$apk_path" ]]; then
	echo "Quest APK not found at: $apk_path"
	echo "Build it with: godot --headless --path . --export-debug 'Meta Quest' '$apk_path'"
	exit 1
fi

device_count="$($adb_command devices | awk 'NR > 1 && $2 == "device" { count++ } END { print count + 0 }')"
if [[ "$device_count" -eq 0 ]]; then
	echo "No authorized Quest detected."
	echo "Connect it by USB, put on the headset, and approve the USB debugging prompt."
	exit 1
fi

echo "Installing CourtSide on the connected Quest..."
"$adb_command" install -r "$apk_path"

echo "Launching CourtSide..."
"$adb_command" shell monkey \
	-p com.sourabh.courtside \
	-c android.intent.category.LAUNCHER 1 >/dev/null

echo "CourtSide is installed and launching in the headset."
