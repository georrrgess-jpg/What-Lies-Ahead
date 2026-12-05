#!/bin/bash
# Runs a heavy program (Godot, Blender's Python) under a machine-wide limit:
# at most WLA_SLOTS (default 3) at once, and a new one starts only while at
# least WLA_MIN_FREE_MB (default 3500) of memory is free. The cloud machines
# have about 15 GB and no swap: running out of memory restarts the machine
# and kills every job, so parallel lanes must share this gate.
#   slot_run.sh <program> [args...]
REAL="$1"; shift
SLOTS="${WLA_SLOTS:-3}"
MIN_FREE="${WLA_MIN_FREE_MB:-3500}"
LOCKDIR="${WLA_LOCKDIR:-/tmp/heavy_slots}"
mkdir -p "$LOCKDIR"
while true; do
  avail=$(awk '/MemAvailable/ {print int($2/1024)}' /proc/meminfo)
  if [ "$avail" -ge "$MIN_FREE" ]; then
    for i in $(seq 1 "$SLOTS"); do
      exec {fd}>"$LOCKDIR/slot$i"
      if flock -n "$fd"; then
        exec "$REAL" "$@"
      fi
      exec {fd}>&-
    done
  fi
  sleep 3
done
