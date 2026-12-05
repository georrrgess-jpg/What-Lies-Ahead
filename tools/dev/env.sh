# What Lies Ahead developer environment. Source it from any directory:
#   source tools/dev/env.sh
# Sets:
#   WLA          the project root
#   GODOT        Godot 4.7.1 through the machine-wide slot limit (slot_run.sh)
#   BPY          Blender's Python (the bpy module) through the same limit
#   GODOT_REAL / BPY_REAL   the programs themselves (no limit: quick, light calls only)
# and the shell helpers:
#   gd  <args>   headless Godot in the project:   gd --script res://tools/economy_probe.gd
#   gdx <args>   Godot with a renderer (xvfb):    gdx --script res://tools/weapon_sheet.gd -- out ...
#   bpy <script> Blender Python:                  bpy art/blender/build_weapons_ringmaster.py
# Tools live in $WLA_TOOLS (default ~/.cache/wla-tools); tools/dev/setup.sh installs them.

WLA="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/../.." && pwd)"
export WLA
export WLA_TOOLS="${WLA_TOOLS:-$HOME/.cache/wla-tools}"
export GODOT_VERSION="4.7.1"

_wla_find_godot() {
  for c in "$GODOT_REAL" "$WLA_TOOLS/godot/Godot_v${GODOT_VERSION}-stable_linux.x86_64" "$(command -v godot 2>/dev/null)"; do
    [ -n "$c" ] && [ -x "$c" ] && { echo "$c"; return; }
  done
}
_wla_find_bpy() {
  for c in "$BPY_REAL" "$WLA_TOOLS/bvenv/bin/python"; do
    [ -n "$c" ] && [ -x "$c" ] && { echo "$c"; return; }
  done
}
export GODOT_REAL="$(_wla_find_godot)"
export BPY_REAL="$(_wla_find_bpy)"
export GODOT="$WLA/tools/dev/godot_slot.sh"
export BPY="$WLA/tools/dev/bpy_slot.sh"

if [ -z "$GODOT_REAL" ] || [ -z "$BPY_REAL" ]; then
  echo "tools/dev/env.sh: missing $( [ -z "$GODOT_REAL" ] && echo 'Godot ' )$( [ -z "$BPY_REAL" ] && echo 'bpy' ) - run: bash tools/dev/setup.sh" >&2
fi

gd()  { "$GODOT" --headless --audio-driver Dummy --path "$WLA" "$@" 2>&1; }
gdx() { xvfb-run -a -s "-screen 0 1920x1080x24" "$GODOT" --audio-driver Dummy --rendering-driver opengl3 --path "$WLA" "$@" 2>&1; }
bpy() { (cd "$WLA" && "$BPY" "$@") 2>&1; }
