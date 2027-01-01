#!/usr/bin/env bash
# Runs all rule tests, the click-through play test and the flights in the real scene, one process per test file, side by side. Usage: tools/test.sh
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"; out="$(mktemp -d)"; trap 'rm -r "$out"' EXIT
"$GODOT" --headless --path . --import 2>&1 | grep -A2 -E 'SCRIPT ERROR|Parse Error|^ERROR'
pids=()
for f in tests/test_*.gd; do n="$(basename "$f" .gd)"; [[ $n == test_case ]] && continue
  # The economy plays whole careers, so each of its tests gets a process of its own, with saves of its own.
  only=(""); [[ $n == test_economy ]] && mapfile -t only < <(grep -oP '^func \Ktest_\w+' "$f")
  for t in "${only[@]}"; do mkdir -p "$out/saves/$n$t"; XDG_DATA_HOME="$out/saves/$n$t" timeout 110 "$GODOT" --headless --path . --script res://tests/run_tests.gd -- "$n" $t > "$out/$n$t" 2>&1 & pids+=($!); done; done
for i in 0 1 2; do timeout 110 "$GODOT" --headless --fixed-fps 60 --path . --script res://tests/balloon_flow.gd -- $i > "$out/balloon_flow$i" 2>&1 & pids+=($!); done
for n in play_flow flight_flow; do timeout 110 "$GODOT" --headless --fixed-fps 60 --path . --script "res://tests/$n.gd" > "$out/$n" 2>&1 & pids+=($!); done
status=0; for p in "${pids[@]}"; do wait "$p" || status=1; done
grep -hvE -d skip '^(Godot Engine|ok |BOOT_OK|TRACE|$)' "$out"/*
exit $status
