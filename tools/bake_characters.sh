#!/usr/bin/env bash
# Sculpts player/models/*.res again, a few characters side by side. Usage: tools/bake_characters.sh [character id ...]
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"; mkdir -p player/models
(( $# )) || set -- $(sed -nE 's/^\[sub_resource .*id="c_([a-z]+)"\]$/\1/p' data/catalog.tres)
"$GODOT" --headless --path . --import 2>&1 | grep -A2 -E 'SCRIPT ERROR|Parse Error|^ERROR' || true
printf '%s\n' "$@" | xargs -P 8 -I{} "$GODOT" --headless --path . --script res://tools/godot/bake_characters.gd -- {} 2>&1 | grep -vE '^(Godot Engine|$)' | head -n 60
