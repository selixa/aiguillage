#!/bin/zsh
# Builds Aiguillage.app (ad hoc signature). Usage: ./build.sh [install]
set -e
cd "$(dirname "$0")"
swift build -c release
APP=build/Aiguillage.app
rm -rf $APP && mkdir -p $APP/Contents/MacOS
cp .build/release/Aiguillage .build/release/AiguillageHost $APP/Contents/MacOS/
mkdir -p $APP/Contents/Resources && cp -R extension $APP/Contents/Resources/extension
cp Resources/Info.plist $APP/Contents/
cp Resources/AppIcon.icns $APP/Contents/Resources/
cp -R Resources/en.lproj Resources/fr.lproj $APP/Contents/Resources/
codesign --force --sign - $APP
echo "OK → $APP"
if [[ "$1" == install ]]; then
  pkill -x Aiguillage 2>/dev/null || true
  rm -rf /Applications/Aiguillage.app && cp -R $APP /Applications/
  echo "Installed in /Applications"
fi
