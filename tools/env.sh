# Shared settings for the tool scripts. Override any of these in your environment.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Names of your own machines go into tools/env.local.sh, which git ignores.
if [[ -f "$ROOT/tools/env.local.sh" ]]; then source "$ROOT/tools/env.local.sh"; fi
GODOT="${GODOT:-$HOME/.local/opt/godot-4.8/godot}"
EMU_HOST="${EMU_HOST:-}"
EMU_DIR="${EMU_DIR:-ice-suffering-emulator}"
PACKAGE="com.icesuffering.game"
