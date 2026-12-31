#!/usr/bin/env bash
# Exports the debug APKs and the web build.
# Usage: tools/export.sh [android|web|gl|all]. "gl" is the debug APK forced to OpenGL.
set -euo pipefail
source "$(dirname "$0")/env.sh"
what="${1:-all}"
cd "$ROOT"
mkdir -p build/android build/web build/logs
rm -f build/logs/{import,android,android-gl,web,licences}.log
"$GODOT" --headless --path . --import > build/logs/import.log 2>&1
pids=()
export_one() { "$GODOT" --headless --path . "$1" "$2" "$3" > "build/logs/$4.log" 2>&1; }
# The Android exports share a temporary file name, so they run one after the other.
android_exports() {
  if [[ $what == android || $what == all ]]; then export_one --export-debug "Android Debug" build/android/ice_suffering-debug.apk android; fi
  if [[ $what == gl || $what == all ]]; then export_one --export-debug "Android Debug OpenGL" build/android/ice_suffering-debug-gl.apk android-gl; fi
}
android_exports & pids+=($!)
if [[ $what == web || $what == all ]]; then export_one --export-release "Web" build/web/index.html web & pids+=($!); fi
status=0
for p in "${pids[@]}"; do wait "$p" || status=1; done
# The engine puts the app icon in the browser tab. This one is drawn for that small size.
if [[ $what == web || $what == all ]]; then cp icons/favicon.png build/web/index.icon.png || status=1; fi
if [[ $what == web || $what == all ]]; then node tools/web/fresh.mjs build/web/index.service.worker.js || status=1; fi
# The licences of the engine and the font ask that their texts travel with the game.
if [[ $what == web || $what == all ]]; then "$GODOT" --headless --path . --script res://tools/godot/licences.gd -- "$ROOT/build/web/licences.txt" > build/logs/licences.log 2>&1 || status=1; fi
if grep -hE -A3 "SCRIPT ERROR|^ERROR|Parse Error" build/logs/*.log; then status=1; fi
ls -l build/android/*.apk 2>/dev/null || true
du -sh build/web
exit $status
