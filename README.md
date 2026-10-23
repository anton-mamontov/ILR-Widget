# ILR Countdown

A macOS desktop widget that counts down to UK Indefinite Leave to Remain: days left, hours and minutes left today, and one square for every day of the five-year qualifying period.

![ILR Countdown widgets in large, medium and small sizes](docs/preview.png)

## Install

Paste this into Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/anton-mamontov/ILR-Widget/main/install.sh | zsh
```

It downloads the latest release, installs **ILR Countdown** into Applications and opens it. Needs macOS 15 or later; works on Apple Silicon and Intel.

Then:

1. The app asks **when you arrived in the UK**. Pick the date and click **Start countdown**. Every widget uses this date; change it later with **Change arrival date** in the app.
2. Right-click the desktop → **Edit Widgets…**, search for **ILR Countdown** and drag a size onto the desktop.

Until a date is set, the widget shows "When did you arrive in the UK?"; clicking it opens the app.

To keep the widget in colour while other apps are open: **System Settings → Desktop & Dock → Dim widgets on desktop → Never**.

## How it counts

- The target date is exactly five years after the arrival date.
- **Days** are whole days left after today; the **hours and minutes** count down to midnight and update every minute.
- Each row of squares is one year of the qualifying period, from one arrival anniversary to the next: done days are filled, today glows, the rest are dim.
- **Year N · done/total** shows progress through the current year.

This is a countdown, not immigration advice. Check the qualifying period and the earliest application date for your own visa route on [gov.uk](https://www.gov.uk/settle-in-the-uk).

## Build from source

Requires Xcode 26. On a fresh Mac, run `xcodebuild -runFirstLaunch` once.

```bash
./build.sh
```

builds a universal app, installs it into `/Applications` and opens it.

```bash
./build.sh package
```

builds `dist/ILR-Countdown.zip` for a release instead.

There is no Xcode project: [build.sh](build.sh) drives `swiftc` and `actool` directly and signs the app ad hoc. The arrival date lives in `~/Library/Application Support/ILR Countdown/arrival.json`; the app's sandbox may write there and the widget's may read it.

To redraw the icon after editing [Tools/MakeIcon.swift](Tools/MakeIcon.swift):

```bash
mkdir -p build && xcrun swiftc -parse-as-library -target arm64-apple-macos15.0 Shared/*.swift Tools/MakeIcon.swift -o build/make-icon && build/make-icon Resources/Assets.xcassets/AppIcon.appiconset
```

## Release

```bash
./build.sh package
```

```bash
gh release create v1.0.0 dist/ILR-Countdown.zip --title "ILR Countdown 1.0.0"
```

The installer always fetches the latest release.

## Layout

| Path | What it holds |
| --- | --- |
| `Shared/` | Countdown maths, the stored arrival date and the widget views |
| `Widget/` | The WidgetKit extension |
| `App/` | The app window: asks for the arrival date, mirrors the widget and explains setup |
| `Resources/` | Info.plists, sandbox entitlements and the icon asset catalog |
| `Tools/MakeIcon.swift` | Draws the app icon into `Resources/Assets.xcassets` |
| `install.sh` | The one-line installer |
