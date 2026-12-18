#!/bin/sh
# Builds Sonorus, puts it in /Applications (so Spotlight and Launchpad find it) and opens it.
set -e
cd "$(dirname "$0")/.."
Scripts/build-app.sh
pkill -x Sonorus || true
while pgrep -xq Sonorus; do sleep 0.2; done
rm -rf /Applications/Sonorus.app
cp -R build/Sonorus.app /Applications/
open /Applications/Sonorus.app
echo "Installed /Applications/Sonorus.app"
