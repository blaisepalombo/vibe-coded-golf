#!/bin/bash
# Copies the game into the app and makes the Xcode project. Needs a Mac with XcodeGen.
set -euo pipefail
cd "$(dirname "$0")"
rm -rf Web && mkdir -p Web/icons
cp ../index.html ../config.js ../manifest.webmanifest ../*.mp3 Web/
cp ../icons/*.png Web/icons/
command -v xcodegen >/dev/null || brew install xcodegen
xcodegen generate
