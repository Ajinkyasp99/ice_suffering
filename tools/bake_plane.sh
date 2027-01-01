#!/usr/bin/env bash
# Builds the aeroplane and the parachute again: items/models/plane*.res, chute*.res and items/plane.png.
# Usage: tools/bake_plane.sh. Needs the packages of tools/web (npm ci) and Chrome.
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"; mkdir -p items/models
parts="$(mktemp -d)"; trap 'rm -r "$parts"' EXIT
node tools/plane/bake.mjs "$parts"
"$GODOT" --headless --path . --script res://tools/godot/bake_plane.gd -- "$parts" 2>&1 | grep -vE '^(Godot Engine|$)'
