#!/bin/sh
# Builds the page people play in a browser, into build/web. GODOT is the Godot 4.8 program.
set -e
cd "$(dirname "$0")/.."
rm -rf build/web && mkdir -p build/web
"${GODOT:-godot}" --headless --path . --import
"${GODOT:-godot}" --headless --path . --export-release Web
cd build/web
printf 'window.PACK = "%s";\n' "$(base64 < index.pck | tr -d '\n')" > pack.js
rm -f index.pck index.png index.icon.png index.apple-touch-icon.png
