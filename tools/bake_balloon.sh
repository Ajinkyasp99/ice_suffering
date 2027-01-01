#!/usr/bin/env bash
# Builds the hot air balloon and its rope ladder again: items/models/balloon*.res.
# Usage: tools/bake_balloon.sh. Needs the packages of tools/web (npm ci).
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"; mkdir -p items/models
parts="$(mktemp -d)"; trap 'rm -r "$parts"' EXIT
node tools/balloon/bake.mjs "$parts"
"$GODOT" --headless --path . --script res://tools/godot/bake_plane.gd -- "$parts" 2>&1 | grep -vE '^(Godot Engine|$)'
