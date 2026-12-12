#!/bin/bash
# Builds Acordado.app, signs it (ad hoc by default) and installs it to ~/Applications.
#   SIGN_IDENTITY="Name of a code-signing identity"  use a real identity instead of ad hoc
#   NO_INSTALL=1   only build into build-staging/ (does not install or launch)
#   NO_OPEN=1      install but do not launch
set -euo pipefail
cd "$(dirname "$0")"
SIGN="${SIGN_IDENTITY:--}"
echo "Signing: $([ "$SIGN" = "-" ] && echo "ad hoc" || echo "$SIGN")"
if [ "${NO_INSTALL:-0}" = 1 ]; then OUT=build-staging/Acordado.app; rm -rf build-staging; else OUT=build/Acordado.app; rm -rf build; fi
mkdir -p $OUT/Contents/MacOS
/usr/bin/swiftc -O -swift-version 5 -target arm64-apple-macos14.0 src/*.swift -o $OUT/Contents/MacOS/Acordado
cp Info.plist $OUT/Contents/Info.plist
mkdir -p $OUT/Contents/Resources; cp icone/AppIcon.icns $OUT/Contents/Resources/AppIcon.icns
cp -R Resources/*.lproj $OUT/Contents/Resources/
codesign --force --deep -s "$SIGN" $OUT
if [ "${NO_INSTALL:-0}" = 1 ]; then echo "Built $OUT (not installed)"; exit 0; fi
DEST="$HOME/Applications/Acordado.app"
if pgrep -x Acordado >/dev/null; then pkill -TERM -x Acordado || true; sleep 2; fi
mkdir -p "$HOME/Applications"; rm -rf "$DEST"; ditto $OUT "$DEST"
codesign --force --deep -s "$SIGN" "$DEST"
echo "Installed to $DEST"
[ "${NO_OPEN:-0}" = 1 ] || open "$DEST"
