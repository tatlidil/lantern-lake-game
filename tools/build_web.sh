#!/bin/sh
# Reproducible release Web export: regenerate art, map and sounds, run tests, export to build/web.
# Usage (from the project root):  sh tools/build_web.sh
set -e
cd "$(dirname "$0")/.."
# build/ is not in git; create it (with .gdignore so Godot does not import exports).
mkdir -p build && touch build/.gdignore
GODOT="${GODOT:-tools/Godot.app/Contents/MacOS/Godot}"
python3 tools/art/generate_art.py
python3 tools/art/generate_map.py
python3 tools/audio/generate_sfx.py
"$GODOT" --headless --import >/dev/null 2>&1 || true
if ! perl -e "alarm 300; exec @ARGV" "$GODOT" --headless res://tests/test_runner.tscn > build/test.log 2>&1; then
  grep -E "FAIL|passed" build/test.log; echo "Tests failed; see build/test.log"; exit 1
fi
grep -E "passed" build/test.log
rm -rf build/web && mkdir -p build/web
"$GODOT" --headless --export-release "Web" build/web/index.html > build/web_build.log 2>&1
python3 -c "import json;p='build/web/index.manifest.json';m=json.load(open(p));m['short_name']='Lantern Lake';json.dump(m,open(p,'w'))"
strings build/web/index.pck | grep -q "camp.map" || { echo "Missing camp.map in index.pck"; exit 1; }
test -f build/web/index.html && test -f build/web/index.wasm && test -f build/web/index.pck
echo "Web build ready in build/web ($(du -sh build/web | cut -f1))"
