#!/usr/bin/env bash
# Installs and launches the debug APK on this game's own emulator, then saves a screenshot and log.
# Usage: tools/emu/run.sh <output-name> [vulkan|gl] [steps-file]
# A steps file is bash that can use: swipe <direction>, key <code>, shot <suffix>, pause <seconds>.
set -euo pipefail
source "$(dirname "$0")/../env.sh"
: "${EMU_HOST:?Set EMU_HOST in tools/env.local.sh to the SSH name of the PC with the emulator}"
name="${1:?output name}"; mode="${2:-vulkan}"; suffix=""; [[ $mode == gl ]] && suffix="-gl"
steps=""; [[ -n ${3:-} ]] && steps="$(base64 -w0 "$3")"
out="$ROOT/build/proof"; mkdir -p "$out"
rsync --rsync-path="$EMU_DIR/bin/rsync" -z --inplace --no-whole-file "$ROOT/build/android/ice_suffering-debug$suffix.apk" "$EMU_HOST:$EMU_DIR/game.apk"
ssh -o BatchMode=yes "$EMU_HOST" bash -s -- "$EMU_DIR" "$PACKAGE" "$name" "$steps" <<'REMOTE'
set -euo pipefail
dir="$HOME/$1"; pkg="$2"; name="$3"; steps="${4:-}"
s="$(cat "$dir/serial")"
a() { timeout 45 adb -s "$s" "$@" < /dev/null; }
avd="$(a shell getprop ro.boot.qemu.avd_name | tr -d '\r')"
[[ $avd == ice-suffering-emu ]] || { echo "Refusing: $s is '$avd', not this game's emulator"; exit 1; }
# This PC is shared: never leave the game rendering after the check.
trap 'a shell am force-stop "$pkg"' EXIT
a install -r "$dir/game.apk"
a shell am force-stop "$pkg"
a logcat -c
a shell settings put secure immersive_mode_confirmations confirmed
activity="$(a shell cmd package resolve-activity --brief -c android.intent.category.LAUNCHER "$pkg" | tail -1 | tr -d '\r')"
a shell am start -W -n "$activity" | grep -E "Status|TotalTime|Error" || true
for _ in $(seq 1 40); do a logcat -d -s godot | grep -q BOOT_OK && break; sleep 1; done
sleep 3
rm -f "$dir/$name"-*.png "$dir/$name.mp4"
if [[ -n $steps ]]; then
  swipe() { case $1 in
    left) a shell input swipe 700 1500 380 1500 90;; right) a shell input swipe 380 1500 700 1500 90;;
    up) a shell input swipe 540 1700 540 1380 90;; down) a shell input swipe 540 1380 540 1700 90;; esac; }
  key() { a shell input keyevent "$1"; }
  shot() { a exec-out screencap -p > "$dir/$name-$1.png"; }
  pause() { sleep "$1"; }
  a shell screenrecord --size 540x1200 --bit-rate 3000000 --time-limit 25 /sdcard/clip.mp4 & rec=$!
  sleep 1
  eval "$(base64 -d <<< "$steps")"
  a shell pkill -INT screenrecord || true
  wait $rec || true
  a pull /sdcard/clip.mp4 "$dir/$name.mp4" > /dev/null; a shell rm -f /sdcard/clip.mp4
fi
a exec-out screencap -p > "$dir/$name.png"
a logcat -d > "$dir/$name.log"
a logcat -d -s godot | grep -m1 BOOT_OK || echo "BOOT_OK NOT SEEN"
a logcat -d -s godot | grep -o "TRACE .*" | grep -v "TRACE state" || true
a logcat -d -s godot | grep -o "TRACE state .*" | awk "NR % 6 == 1" | head -40 || true
echo "pid: $(a shell pidof "$pkg" || echo 'NOT RUNNING')"
echo "errors:"; grep -E "FATAL|AndroidRuntime: |SCRIPT ERROR|USER ERROR|E godot" "$dir/$name.log" | head -20 || true
REMOTE
rsync --rsync-path="$EMU_DIR/bin/rsync" -z --include="$name.png" --include="$name-*.png" --include="$name.log" --include="$name.mp4" --exclude="*" "$EMU_HOST:$EMU_DIR/" -r "$out/"
echo "saved $out/$name.png"
