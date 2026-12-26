#!/usr/bin/env bash
# Runs all rule tests and the click-through play test, one process per test file, side by side. Usage: tools/test.sh
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"; out="$(mktemp -d)"; trap 'rm -r "$out"' EXIT
"$GODOT" --headless --path . --import 2>&1 | grep -A2 -E 'SCRIPT ERROR|Parse Error|^ERROR'
pids=()
for f in tests/test_*.gd; do n="$(basename "$f" .gd)"; [[ $n == test_case ]] && continue
  timeout 110 "$GODOT" --headless --path . --script res://tests/run_tests.gd -- "$n" > "$out/$n" 2>&1 & pids+=($!); done
timeout 110 "$GODOT" --headless --fixed-fps 60 --path . --script res://tests/play_flow.gd > "$out/play_flow" 2>&1 & pids+=($!)
status=0; for p in "${pids[@]}"; do wait "$p" || status=1; done
grep -hvE '^(Godot Engine|ok |BOOT_OK|TRACE|$)' "$out"/*
exit $status
