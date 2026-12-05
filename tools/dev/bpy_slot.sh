#!/bin/bash
# Blender's Python (bpy) through the machine-wide slot limit (see slot_run.sh).
[ -n "$BPY_REAL" ] || source "$(dirname "$0")/env.sh"
exec "$(dirname "$0")/slot_run.sh" "$BPY_REAL" "$@"
