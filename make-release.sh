#!/bin/bash
# Builds dist/Acordado-1.0.0.dmg (+ .sha256) from build.sh output. Does not install or launch the app. Ad hoc signature.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="1.0.0"
NAME="Acordado"
STAGE="dist/dmg-root"
DMG="dist/$NAME-$VERSION.dmg"

NO_INSTALL=1 ./build.sh
rm -rf dist; mkdir -p "$STAGE"
cp -R "build-staging/$NAME.app" "$STAGE/"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" -c "Set :CFBundleVersion 1" "$STAGE/$NAME.app/Contents/Info.plist" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string $VERSION" -c "Add :CFBundleVersion string 1" "$STAGE/$NAME.app/Contents/Info.plist"
codesign --force --deep -s - "$STAGE/$NAME.app"
codesign --verify --verbose=2 "$STAGE/$NAME.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "$NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
(cd dist && shasum -a 256 "$NAME-$VERSION.dmg" > "$NAME-$VERSION.dmg.sha256")
rm -rf "$STAGE" build-staging
echo "Done: $DMG"; cat "$DMG.sha256"
