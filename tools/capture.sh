#!/bin/sh
# Renders the real game for a moment and keeps the last frame as a PNG (visual checks).
# Usage (from the project root): sh tools/capture.sh <name> [game args...]
#   sh tools/capture.sh night --skip-title --time=22 --lit
# Output: build/capture/<name>.png  (opens a game window for ~2 seconds)
set -e
cd "$(dirname "$0")/.."
# build/ is not in git; create it (with .gdignore so Godot does not import exports).
mkdir -p build && touch build/.gdignore
GODOT="${GODOT:-tools/Godot.app/Contents/MacOS/Godot}"
NAME="$1"; shift
OUT="build/capture/$NAME"
rm -rf "$OUT" && mkdir -p "$OUT"
"$GODOT" --path . --resolution 1280x720 --fixed-fps 30 --quit-after "${FRAMES:-50}" \
  --write-movie "$OUT/f.png" -- "$@" > build/capture.log 2>&1 || true
LAST=$(ls "$OUT"/f*.png | tail -1)
cp "$LAST" "build/capture/$NAME.png"
echo "build/capture/$NAME.png"
