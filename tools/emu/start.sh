#!/usr/bin/env bash
# Starts this game's own emulator at low priority. Usage: tools/emu/start.sh [gpu-mode] [restart]
set -euo pipefail
source "$(dirname "$0")/../env.sh"
: "${EMU_HOST:?Set EMU_HOST in tools/env.local.sh to the SSH name of the PC with the emulator}"
ssh -o BatchMode=yes "$EMU_HOST" bash -s -- "$EMU_DIR" "${1:-swangle}" "${2:-}" <<'REMOTE'
set -euo pipefail
dir="$HOME/$1"; gpu="$2"; avd=ice-suffering-emu; sdk="$HOME/Android/Sdk"
s="$(cat "$dir/serial")"; port="${s#emulator-}"
mine() { pgrep -f "qemu-system.*-avd $avd " || true; }
if [[ -n $(mine) && $3 == restart ]]; then
  adb -s "$s" emu kill < /dev/null > /dev/null
  for _ in $(seq 1 20); do [[ -z $(mine) ]] && break; sleep 1; done
fi
if [[ -z $(mine) ]]; then
  ss -ltn | grep -qE ":($port|$((port+1))) " && { echo "Port $port is in use by something else"; exit 1; }
  nice -n 10 setsid nohup "$sdk/emulator/emulator" -avd $avd -port "$port" -no-window -no-audio -no-boot-anim -no-snapshot -gpu "$gpu" -no-metrics > "$dir/emulator.log" 2>&1 < /dev/null &
fi
for _ in $(seq 1 60); do [[ $(timeout 5 adb -s "$s" shell getprop sys.boot_completed 2>/dev/null < /dev/null | tr -d '\r') == 1 ]] && break; sleep 1; done
# A fresh start keeps changing settings for a while, which would restart the game. Wait for quiet.
[[ $3 == restart ]] && sleep 25
echo "$s avd=$(adb -s "$s" shell getprop ro.boot.qemu.avd_name < /dev/null | tr -d '\r') nice=$(ps -o ni= -p "$(mine)")"
adb -s "$s" shell dumpsys SurfaceFlinger < /dev/null | grep -m1 'GLES:'
REMOTE
