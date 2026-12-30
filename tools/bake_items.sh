#!/usr/bin/env bash
# Builds items/models/*.res again: signs, flags, gates, coin, jetpack, magnet, shield. Usage: tools/bake_items.sh
# Needs the packages of tools/web (npm ci).
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"; mkdir -p items/models
parts="$(mktemp -d)"; trap 'rm -r "$parts"' EXIT
node tools/items/models.mjs "$parts"
"$GODOT" --headless --path . --script res://tools/godot/bake_items.gd -- "$parts" 2>&1 | grep -vE '^(Godot Engine|$)'
