#!/bin/bash
# Exports the game as an Xcode project, ready to run on a plugged-in iPhone.
# Needs Godot 4.8 with its iOS export templates. It can run on Linux too: set GODOT, then
# open build/ios/nervewreck.xcodeproj on a Mac with Xcode.
#   game/tools/iphone.sh [Apple team ID] [--icloud]
# Without a team ID, pick your team in Xcode under Signing & Capabilities.
# --icloud turns on iCloud saves. Apple only signs that for paid Developer Program members, so
# with a free account the app won't build.
set -euo pipefail
TEAM=""
ICLOUD=""
for arg in "$@"; do
	case "$arg" in
		--icloud) ICLOUD=1 ;;
		*) TEAM="$arg" ;;
	esac
done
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
perl -pi -e "s/XXXXXXXXXX/$TEAM/ if /DEVELOPMENT_TEAM/; s/DEVELOPMENT_TEAM = ;/DEVELOPMENT_TEAM = \"\";/" "$OUT/nervewreck.xcodeproj/project.pbxproj"

# Lets the game fill an iPhone Duo when it opens, and share its inner screen with another app.
perl -0pi -e 's|\s*<key>UIRequiresFullScreen</key>\s*<true/>||' "$OUT/nervewreck/nervewreck-Info.plist"

if [ -n "$ICLOUD" ]; then
	cat ios/icloud.mm >> "$OUT/nervewreck/dummy.cpp"
	perl -pi -e 's/sourcecode\.cpp\.cpp; path = dummy\.cpp/sourcecode.cpp.objcpp; path = dummy.cpp/' "$OUT/nervewreck.xcodeproj/project.pbxproj"
	perl -0pi -e 's|</dict>|<key>com.apple.developer.ubiquity-kvstore-identifier</key>\n<string>\$(TeamIdentifierPrefix)\$(CFBundleIdentifier)</string>\n</dict>|' "$OUT/nervewreck/nervewreck.entitlements"
	grep -q "sourcecode.cpp.objcpp; path = dummy.cpp" "$OUT/nervewreck.xcodeproj/project.pbxproj"
	grep -q ubiquity-kvstore "$OUT/nervewreck/nervewreck.entitlements"
fi
if [ "$(uname)" = Darwin ]; then open "$OUT/nervewreck.xcodeproj"; fi
