#!/bin/sh
# Builds build/Sonorus.app. Needs only Apple's command line tools, not Xcode.
set -e
cd "$(dirname "$0")/.."
swift build -c release --product Sonorus
app=build/Sonorus.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/Sonorus" "$app/Contents/MacOS/"
cp Support/Info.plist "$app/Contents/"
cp Support/AppIcon.icns "$app/Contents/Resources/"
# Without a paid developer account, macOS treats every build as a new app and asks for permission to
# read Spotify again. Identifying the app by its ID alone lets that permission survive a rebuild.
codesign --force --sign - --requirements '=designated => identifier "local.sonorus.app"' "$app"
echo "Built $app"
