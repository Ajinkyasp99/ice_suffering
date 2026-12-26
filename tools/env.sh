# Shared settings for the tool scripts. Override any of these in your environment.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-$HOME/.local/opt/godot-4.8/godot}"
EMU_HOST="${EMU_HOST:-beeshi-ajinkya}"
EMU_DIR="${EMU_DIR:-ice-suffering-emulator}"
PACKAGE="com.icesuffering.game"
