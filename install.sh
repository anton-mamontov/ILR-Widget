#!/bin/zsh
set -euo pipefail

REPO="anton-mamontov/ILR-Widget"
APP_NAME="ILR Countdown"
DOWNLOAD="https://github.com/$REPO/releases/latest/download/ILR-Countdown.zip"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

macos_major="$(sw_vers -productVersion | cut -d. -f1)"
if (( macos_major < 15 )); then
  echo "ILR Countdown needs macOS 15 or later (this Mac runs $(sw_vers -productVersion))." >&2
  exit 1
fi

if [[ -w /Applications ]]; then
  destination="/Applications"
else
  destination="$HOME/Applications"
  mkdir -p "$destination"
fi
app="$destination/$APP_NAME.app"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

echo "Downloading $APP_NAME…"
curl -fsSL "$DOWNLOAD" -o "$work/ILR-Countdown.zip"
ditto -x -k "$work/ILR-Countdown.zip" "$work"

pkill -x ILRCountdown 2>/dev/null || true
pkill -x ILRWidget 2>/dev/null || true
rm -rf "$app"
ditto "$work/$APP_NAME.app" "$app"
"$LSREGISTER" -f -R "$app"
open "$app"

echo "Installed $app"
echo "Set your arrival date in the ILR Countdown window that just opened."
echo "Then add the widget: right-click the desktop → Edit Widgets… → search \"ILR Countdown\"."
