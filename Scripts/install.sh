#!/bin/zsh
# Builds DeskWidgets and installs it to /Applications.
# Usage: Scripts/install.sh [Local|Release]   (default: Local)
set -euo pipefail
config=${1:-Local}
cd "${0:A:h}/.."
app=/Applications/DeskWidgets.app
if pgrep -f "$app/Contents/MacOS/DeskWidgets" >/dev/null; then echo "Quit DeskWidgets first."; exit 1; fi
if [[ -e $app && $(defaults read $app/Contents/Info CFBundleIdentifier) != com.nidzo.deskwidgets ]]; then
  echo "$app is a different app. Nothing changed."; exit 1
fi
build=$(mktemp -d); trap 'rm -rf $build' EXIT
xcodebuild -project DeskWidgets.xcodeproj -scheme DeskWidgets -configuration $config -derivedDataPath $build -quiet build ${DW_TEAM:+DEVELOPMENT_TEAM=$DW_TEAM}
rm -rf $app
ditto $build/Build/Products/$config/DeskWidgets.app $app
codesign --verify --deep --strict $app
echo "Installed $config build. Open it once so macOS finds the widgets."
