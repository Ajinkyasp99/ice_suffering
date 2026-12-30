#!/usr/bin/env bash
# Sculpts mountain/models/*.res again, a few side by side. Usage: tools/bake_mountain.sh [model ...]
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"; mkdir -p mountain/models
parts="$(mktemp -d)"; trap 'rm -r "$parts"' EXIT
(( $# )) || set -- $(node tools/sculpt/bake.mjs)
printf '%s\n' "$@" | xargs -P 8 -I{} nice node tools/sculpt/bake.mjs "$parts" {}
"$GODOT" --headless --path . --script res://tools/godot/bake_mountain.gd -- "$parts" 2>&1 | grep -vE '^(Godot Engine|$)'
