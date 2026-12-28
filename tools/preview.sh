#!/usr/bin/env bash
# Renders a bot run off-screen, in software. Usage: tools/preview.sh <empty output folder> [frames] [WxH] [home|gallery|ride|crash|tree] [ride] [character]
# RENDERER=mobile draws like the Android app instead of like the web. Both must look the same.
set -euo pipefail
source "$(dirname "$0")/env.sh"
out="${1:?output folder}"; frames="${2:-240}"; size="${3:-540x960}"; mode="${4:-ride}"
mkdir -p "$out"; cd "$ROOT"
renderer=(--rendering-method gl_compatibility --rendering-driver opengl3); [[ ${RENDERER:-} == mobile ]] && renderer=(--rendering-method mobile)
"$GODOT" --headless --path . --import 2>&1 | grep -E 'ERROR|Error' || true
timeout 90 xvfb-run -a -s '-screen 0 1300x1000x24' "$GODOT" --path . "${renderer[@]}" --audio-driver Dummy --resolution "$size" --fixed-fps 15 --write-movie "$out/f.png" --quit-after "$frames" --script res://tests/record_slope.gd -- "$mode" "${@:5}" 2>&1 | grep -E 'ERROR|TRACE [^s]|error|   at: ' || true
