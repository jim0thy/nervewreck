#!/bin/bash
# Exports the game as an Xcode project, ready to run on a plugged-in iPhone.
# Needs Godot 4.8 with its iOS export templates. It can run on Linux too: set GODOT, then
# open build/ios/nervewreck.xcodeproj on a Mac with Xcode.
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
	"$OUT/nervewreck.xcodeproj/xcshareddata/xcschemes/nervewreck.xcscheme"
perl -pi -e "s/XXXXXXXXXX/${1:-}/ if /DEVELOPMENT_TEAM/; s/DEVELOPMENT_TEAM = ;/DEVELOPMENT_TEAM = \"\";/" "$OUT/nervewreck.xcodeproj/project.pbxproj"

# Lets the game fill an iPhone Duo when it opens, and share its inner screen with another app.
perl -0pi -e 's|\s*<key>UIRequiresFullScreen</key>\s*<true/>||' "$OUT/nervewreck/nervewreck-Info.plist"
if [ "$(uname)" = Darwin ]; then open "$OUT/nervewreck.xcodeproj"; fi
