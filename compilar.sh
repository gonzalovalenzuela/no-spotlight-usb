#!/bin/zsh -f
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 Gonzalo Valenzuela

# ES: Compila la app universal en build/ y la firma localmente.
# EN: Builds the universal app in build/ and signs it locally.
set -eu
cd -- "${0:A:h}"

APP="build/No Spotlight USB.app"
BIN="$APP/Contents/MacOS/NoSpotlightUSB"

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Library/LaunchAgents" "$APP/Contents/Resources"
for arch in arm64 x86_64; do
  xcrun swiftc -O -swift-version 5 -warnings-as-errors -module-name NoSpotlightUSB \
    -target "$arch-apple-macos13.0" Sources/*.swift -o "build/$arch"
done
lipo -create build/arm64 build/x86_64 -output "$BIN"
rm build/arm64 build/x86_64
strip -x "$BIN"
cp Info.plist "$APP/Contents/"
cp local.no-spotlight-usb.agent.plist "$APP/Contents/Library/LaunchAgents/"
cp -R Resources/ "$APP/Contents/Resources/"
# ES: En español cada texto es su propia clave.
# EN: In Spanish, each text is its own key.
sed -E 's/^(".*") = ".*";$/\1 = \1;/' Resources/en.lproj/Localizable.strings \
  > "$APP/Contents/Resources/es.lproj/Localizable.strings"
plutil -lint -s Info.plist "$APP"/Contents/Resources/*.lproj/*.strings
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"
print "Lista: ${APP:A}"
