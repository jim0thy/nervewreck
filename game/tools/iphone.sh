#!/bin/bash
# Exports the game as an Xcode project and opens it, ready to run on a plugged-in iPhone.
# Needs a Mac with Xcode, and Godot 4.8 with its iOS export templates.
#   game/tools/iphone.sh [Apple team ID]
# Without a team ID, pick your team in Xcode under Signing & Capabilities.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
OUT=build/ios
rm -rf "$OUT"
mkdir -p "$OUT"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-debug iOS

# Apple's local test shop: purchases work without App Store Connect, and cost nothing.
cp unlock.storekit "$OUT/"
perl -0pi -e 's|(<LaunchAction.*?)(\s*</LaunchAction>)|$1\n      <StoreKitConfigurationFileReference\n         identifier = "../unlock.storekit">\n      </StoreKitConfigurationFileReference>$2|s' \
	"$OUT/deadair.xcodeproj/xcshareddata/xcschemes/deadair.xcscheme"
perl -pi -e "s/XXXXXXXXXX/${1:-}/ if /DEVELOPMENT_TEAM/; s/DEVELOPMENT_TEAM = ;/DEVELOPMENT_TEAM = \"\";/" "$OUT/deadair.xcodeproj/project.pbxproj"
if [ "$(uname)" = Darwin ]; then open "$OUT/deadair.xcodeproj"; fi
