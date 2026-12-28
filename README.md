# ILR Countdown

A macOS desktop widget that counts down to UK Indefinite Leave to Remain: days left, hours and minutes left today, and one square for every day until you can apply for a British passport. It also shows when you can apply for ILR, and an optimistic three-year path for high earners.

![The large widget in its Progress and Details views, and the medium and small widgets](docs/preview.png)

## Install

Paste this into Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/anton-mamontov/ILR-Widget/main/install.sh | zsh
```

It downloads the latest release, installs **ILR Countdown** into Applications and opens it. Needs macOS 15 or later; works on Apple Silicon and Intel.

Then:

1. The app asks **when you arrived in the UK**. Pick the date, set when your **optimistic path** starts (it follows the arrival date until you change it) and click **Start countdown**. Every widget uses these dates; change them later with **Change dates** in the app. Not on the three-year path? Turn off **Show optimistic path** there and it disappears everywhere.
2. Right-click the desktop → **Edit Widgets…**, search for **ILR Countdown** and drag a size onto the desktop.

The switch at the top of the app picks what the medium and large widgets show:

- **Progress**: the grid, plus how far along ILR and the passport are in the large widget.
- **Details**: the dates and what each colour means, plus the rules in the large widget.

**Update** redraws the app window and every widget straight away. You rarely need it: they redraw at midnight, when you open the app and when you save.

Until a date is set, the widget shows "When did you arrive in the UK?"; clicking it opens the app.

To keep the widget in colour while other apps are open: **System Settings → Desktop & Dock → Dim widgets on desktop → Never**.

## How it counts

- The ILR date is exactly five years after the arrival date.
- The **optimistic path** (blue) is three years from the day you started earning £125,141 or more. It is hidden if it would not finish before the five-year date.
- The **application window** (green) is the last 28 days before each ILR date: [the earliest you can apply](https://www.gov.uk/indefinite-leave-to-remain-tier-2-t2-skilled-worker-visa) for ILR.
- The **passport** date (finish flag) is the first day you can [apply for citizenship](https://www.gov.uk/apply-citizenship-indefinite-leave-to-remain), which comes before the passport itself. You need five years in the UK **and** one year with ILR, so it is whichever comes later. The first day of each period counts, so it is complete the day before the anniversary: arrive on 1 June 2025 and five years are up on 31 May 2030. Dim purple is the wait from ILR to that day. The date assumes ILR is granted on the ILR date; a later decision moves it back.
- **Percentages** run from arrival to the ILR or passport date. Optimistic ILR runs from the day that path starts.
- **Days** are whole days left after today; the **hours and minutes** count down to midnight and update every minute.
- Each block of squares is one year, from one arrival anniversary to the next. Five years lead to ILR and the sixth to the passport: done days are filled, today glows, the rest are dim.
- **Year N · done/total** shows progress through the current year.

The three-year route comes from the government's [November 2026 consultation response](https://www.gov.uk/government/consultations/earned-settlement/outcome/a-fairer-pathway-to-settlement-government-response-to-the-consultation), which asks for £125,141 a year in three of the last four years. As of December 2026 it is not in the Immigration Rules, so its dates, and its 28-day window, are an estimate.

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

There is no Xcode project: [build.sh](build.sh) drives `swiftc` and `actool` directly and signs the app ad hoc. Your dates and choices live in `~/Library/Application Support/ILR Countdown/arrival.json`; the app's sandbox may write there and the widget's may read it.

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
| `Shared/` | Countdown maths, the stored settings and the widget views |
| `Widget/` | The WidgetKit extension |
| `App/` | The app window: asks for the dates, mirrors the widget and explains setup |
| `Resources/` | Info.plists, sandbox entitlements and the icon asset catalog |
| `Tools/MakeIcon.swift` | Draws the app icon into `Resources/Assets.xcassets` |
| `install.sh` | The one-line installer |
