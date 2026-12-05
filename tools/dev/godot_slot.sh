#!/bin/bash
# Godot through the machine-wide slot limit (see slot_run.sh); GODOT_REAL from env.sh.
[ -n "$GODOT_REAL" ] || source "$(dirname "$0")/env.sh"
exec "$(dirname "$0")/slot_run.sh" "$GODOT_REAL" "$@"
