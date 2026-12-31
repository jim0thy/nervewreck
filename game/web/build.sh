#!/bin/sh
# Builds the page people play in a browser, into build/web. GODOT is the Godot 4.8 program.
# Add --pages for a normal web host such as GitHub Pages, which can serve Godot's own files.
set -e
cd "$(dirname "$0")/.."
rm -rf build/web && mkdir -p build/web
"${GODOT:-godot}" --headless --path . --import
"${GODOT:-godot}" --headless --path . --export-release Web
cd build/web
rm -f index.png index.icon.png index.apple-touch-icon.png
if [ "$1" = --pages ]; then
  grep -v 'src="pack.js"' index.html > page && mv page index.html
  touch .nojekyll
  exit
fi
printf 'window.PACK = "%s";\n' "$(base64 < index.pck | tr -d '\n')" > pack.js
rm -f index.pck
