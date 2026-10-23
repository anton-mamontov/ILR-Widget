#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"

MODE="${1:-install}"
APP_NAME="ILR Countdown"
DEPLOYMENT_TARGET=15.0
ARCHS=(arm64 x86_64)
SDK="$(xcrun --sdk macosx --show-sdk-path)"
APP="build/$APP_NAME.app"
APPEX="$APP/Contents/PlugIns/ILRWidget.appex"
INSTALL="/Applications/$APP_NAME.app"
PACKAGE="dist/ILR-Countdown.zip"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

case "$MODE" in
  install|package) ;;
  *) echo "usage: ./build.sh [install|package]" >&2; exit 64 ;;
esac

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APPEX/Contents/MacOS"

WIDGET_SOURCES=(Shared/*.swift Widget/*.swift)
APP_SOURCES=(Shared/*.swift App/*.swift)
WIDGET_SLICES=()
APP_SLICES=()
for arch in "${ARCHS[@]}"; do
  mkdir -p "build/$arch"
  target="$arch-apple-macos$DEPLOYMENT_TARGET"
  xcrun swiftc -O -parse-as-library -application-extension -module-name ILRWidget -target "$target" -sdk "$SDK" \
    -Xlinker -e -Xlinker _NSExtensionMain \
    "${WIDGET_SOURCES[@]}" -o "build/$arch/ILRWidget"
  xcrun swiftc -O -parse-as-library -module-name ILRCountdown -target "$target" -sdk "$SDK" \
    "${APP_SOURCES[@]}" -o "build/$arch/ILRCountdown"
  WIDGET_SLICES+=("build/$arch/ILRWidget")
  APP_SLICES+=("build/$arch/ILRCountdown")
done
lipo -create "${WIDGET_SLICES[@]}" -output "$APPEX/Contents/MacOS/ILRWidget"
lipo -create "${APP_SLICES[@]}" -output "$APP/Contents/MacOS/ILRCountdown"

cp Resources/Widget-Info.plist "$APPEX/Contents/Info.plist"
cp Resources/App-Info.plist "$APP/Contents/Info.plist"
for bundle in "$APP" "$APPEX"; do
  mkdir -p "$bundle/Contents/Resources"
  xcrun actool Resources/Assets.xcassets --compile "$bundle/Contents/Resources" \
    --platform macosx --minimum-deployment-target "$DEPLOYMENT_TARGET" --app-icon AppIcon \
    --output-partial-info-plist build/assets-partial.plist --errors > /dev/null
done
BUILD_NUMBER="$(date +%Y%m%d%H%M%S)"
for plist in "$APPEX/Contents/Info.plist" "$APP/Contents/Info.plist"; do
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$plist"
done

codesign --force --sign - --options runtime --entitlements Resources/Widget.entitlements "$APPEX"
codesign --force --sign - --options runtime --entitlements Resources/App.entitlements "$APP"

if [[ $MODE == package ]]; then
  mkdir -p dist
  rm -f "$PACKAGE"
  ditto -c -k --keepParent "$APP" "$PACKAGE"
  "$LSREGISTER" -u "$APP" 2>/dev/null || true
  rm -rf "$APP"
  echo "Packaged $PACKAGE"
  exit 0
fi

pkill -x ILRCountdown || true
pkill -x ILRWidget || true
rm -rf "$INSTALL"
cp -R "$APP" "$INSTALL"
"$LSREGISTER" -u "$APP" 2>/dev/null || true
rm -rf "$APP"
"$LSREGISTER" -f -R "$INSTALL"
open "$INSTALL"

echo "Installed $INSTALL"
