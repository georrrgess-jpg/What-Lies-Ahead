#!/bin/bash
# Installs the tools the build needs into $WLA_TOOLS (default ~/.cache/wla-tools),
# skipping what is already there:
#   godot/   Godot 4.7.1 (the same build the release workflow uses)
#   bvenv/   a Python venv with Blender's bpy module (5.3), for art/blender/*.py
# Then imports the project once so the first check is fast.
#   bash tools/dev/setup.sh            # everything
#   bash tools/dev/setup.sh --no-import
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WLA_TOOLS="${WLA_TOOLS:-$HOME/.cache/wla-tools}"
GODOT_VERSION="4.7.1"
BPY_VERSION="5.3.0"
mkdir -p "$WLA_TOOLS"

godot_bin="$WLA_TOOLS/godot/Godot_v${GODOT_VERSION}-stable_linux.x86_64"
if [ ! -x "$godot_bin" ]; then
  echo "setup: downloading Godot ${GODOT_VERSION}"
  mkdir -p "$WLA_TOOLS/godot"
  curl -fsSL --retry 3 -o "$WLA_TOOLS/godot/godot.zip" \
    "https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip"
  (cd "$WLA_TOOLS/godot" && unzip -oq godot.zip && rm -f godot.zip)
  chmod +x "$godot_bin"
fi
"$godot_bin" --version

py="$WLA_TOOLS/bvenv/bin/python"
if [ ! -x "$py" ] || ! "$py" -c "import bpy" 2>/dev/null; then
  echo "setup: creating the bpy venv (Blender ${BPY_VERSION} as a Python module)"
  syspy="$(command -v python3.13 || command -v python3)"
  "$syspy" -m venv --system-site-packages "$WLA_TOOLS/bvenv"
  "$py" -m pip install --quiet "bpy==${BPY_VERSION}"
fi
"$py" -c "import bpy; print('bpy', bpy.app.version_string)"

for tool in xvfb-run unzip flock; do
  command -v "$tool" >/dev/null || echo "setup: warning: '$tool' is not installed (needed for renders / locks)"
done

if [ "${1:-}" != "--no-import" ]; then
  echo "setup: importing the project (first import takes a few minutes)"
  "$godot_bin" --headless --audio-driver Dummy --path "$ROOT" --import >/dev/null 2>&1 || true
fi
echo "setup: done. Use: source tools/dev/env.sh"
