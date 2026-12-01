<div align="center">

# InstaOled

**A pure black (OLED) theme for Instagram on iOS — plus InstaNoLG, to turn off Liquid Glass.**

Instagram's dark mode is a dark blue-gray (`#0C1014`). InstaOled turns it into true black `#000000`,
so OLED pixels switch off: deeper contrast, less glare at night and a little battery saved.

[![Build](https://github.com/userinda12/InstaOled/actions/workflows/build.yml/badge.svg)](https://github.com/userinda12/InstaOled/actions/workflows/build.yml)
[![InstaOled](https://img.shields.io/github/v/release/userinda12/InstaOled?filter=v*&label=InstaOled)](https://github.com/userinda12/InstaOled/releases?q=InstaOled&expanded=true)
[![InstaNoLG](https://img.shields.io/github/v/release/userinda12/InstaOled?filter=nolg-v*&label=InstaNoLG)](https://github.com/userinda12/InstaOled/releases?q=InstaNoLG&expanded=true)

</div>

---

## Two tweaks, one repository

| Tweak | What it does | Release tags |
|---|---|---|
| **InstaOled** | Pure black theme | `vX.Y.Z` |
| **[InstaNoLG](#instanolg)** | Turns off Liquid Glass everywhere in Instagram | `nolg-vX.Y.Z` |

Each one is a standalone dylib with its own `.deb` packages. Install either, or both: they hook
different methods, define no shared Objective-C classes and keep separate safe-mode counters, so
they never get in each other's way.

## Contents

- [Features](#features)
- [Compatibility](#compatibility)
- [Installation](#installation)
- [How it works](#how-it-works)
- [In-app menu](#in-app-menu)
- [Safe mode](#safe-mode)
- [InstaNoLG](#instanolg)
- [Known limitations](#known-limitations)
- [Building](#building)
- [Project layout](#project-layout)
- [Releasing](#releasing)
- [Troubleshooting](#troubleshooting)
- [Disclaimer](#disclaimer)

## Features

- **True black everywhere**: feed, profile, settings, notifications, lists, direct messages.
- **Forced dark mode** across the whole app, including alerts and menus.
- **Readable DMs**: the thread background is black, received bubbles stay a very dark gray.
- **Dark keyboard** in every text field.
- **Buttons stay visible**: gray buttons (*Message*, *Following*, *Remove*…) are left untouched.
- **Shapes stay readable**: search bars and black cards get a thin outline so they stay visible on black.
- **Meta Accounts Center** turns black too (its dark teal is handled separately from Instagram's grays).
- **Always on, zero settings.**
- **In-app menu**: tap **Home four times** to see the version, Instagram compatibility, the active mods and the credits.
- **Standalone dylib**: no Substrate or ElleKit required, ideal for sideloading.
- **Crash-safe**: an automatic [safe mode](#safe-mode) disables risky hooks if Instagram fails to launch.

## Compatibility

| | |
|---|---|
| Tested on | Instagram **457.0.0** · iOS **27.2.1** |
| Minimum iOS | 14.0 |
| Architecture | arm64 |
| Install methods | Sideloaded IPA, rootless jailbreak, rootful jailbreak |

Instagram changes its internals often. Every hook is guarded (it only installs if the class or
method exists), so a newer Instagram build degrades gracefully instead of crashing.

## Installation

Download the files from the [releases](https://github.com/userinda12/InstaOled/releases):
`vX.Y.Z` for InstaOled, `nolg-vX.Y.Z` for InstaNoLG.

| File | Use |
|---|---|
| `InstaOled_x.y.z.dylib` · `InstaNoLG_x.y.z.dylib` | Sideloading (no jailbreak) |
| `com.instaoled.tweak_…_iphoneos-arm64.deb` · `com.instanolg.tweak_…_iphoneos-arm64.deb` | Rootless jailbreak (Dopamine, palera1n rootless) |
| `com.instaoled.tweak_…_iphoneos-arm.deb` · `com.instanolg.tweak_…_iphoneos-arm.deb` | Rootful jailbreak |

### Sideloading (no jailbreak)

1. Get a **decrypted** Instagram IPA.
2. Open it in your signer (Feather, Sideloadly, Esign…) and add `InstaOled_x.y.z.dylib` and/or
   `InstaNoLG_x.y.z.dylib` as tweaks.
   *Injecting Substrate/ElleKit is not needed.*
3. Sign and install, then launch Instagram.

### Jailbroken devices

Install the `.deb` that matches your jailbreak with your package manager (Sileo, Zebra…) or
`dpkg -i`, then respring or restart Instagram.

> Upgrading from a build named *InstaBlack* (`com.instablack.tweak`)? Uninstall it first.

## How it works

InstaOled hooks the Objective-C runtime directly (Logos `internal` generator), in layers. Each
layer catches what the previous one misses:

| Layer | Source | What it does |
|---|---|---|
| Color creation | `Sources/Hooks/ColorCreation.x` | Any near-neutral gray darker than 13 % brightness (the `#0C1014` background, the `#191C1F` sheets and pickers, and their neighbours) and Meta's dark teal (`#152127`, `#172025`, `#1E272C`) are created as black, alpha kept. Covers almost every screen at once. |
| Design-system palette | `Sources/Hooks/Palette.x` | Instagram's `DSPColor` palette: the dark background value and its *elevated* variant become black at creation. |
| Views | `Sources/Tweak.x` | `-[UIView setBackgroundColor:]`: dark grays up to 20 % brightness on Instagram's own views and public UIKit containers. |
| Layers | `Sources/Tweak.x` | `CALayer` backgrounds and `CAGradientLayer` stops set without going through a view. |
| Special cases | `Sources/Hooks/*.x` | IGDS list cells (Settings), DM containers (received bubbles `#262626`), keyboard, forced dark mode, outlines for search bars and black cards. |

Guard rails:

- **Neutral only**: colors whose components differ by more than 0.06 (accents, blues, purples…) are never touched.
- **Brightness thresholds** keep buttons (`#25292E` about 18 %, `#2B3036` about 21 %) visible.
- **Opaque only** for views and layers: translucent scrims and veils are left alone.
- **Excluded**: images, videos, camera, blur and glass views, keyboard, status bar, controls (for layers) and DM bubbles.
- **Hot paths are cheap**: layer and gradient hooks read color components without allocating and
  bail out before any view lookup; class decisions are cached per `Class`.

## In-app menu

Tap the **Home** tab four times in a row (less than half a second between taps) to open the
InstaOled sheet, with a light haptic tap:

| Section | Content |
|---|---|
| Status | InstaOled version, Instagram version (green when tested, orange with a warning otherwise), safe-mode state |
| Active mods | Every hook group, with a check mark when it is actually installed on this device |
| Companion tweaks | Whether [InstaNoLG](#instanolg) is loaded (tap to open its documentation) |
| Credits | Author, tools, link to this repository |

The Home tab is detected structurally (first fifth of the bottom tab bar, last fifth in
right-to-left languages), so it keeps working when Instagram renames its tab bar classes.

## Safe mode

If Instagram crashes within 15 seconds of launching several times in a row, InstaOled backs off
on its own:

| Failed launches in a row | Effect |
|---|---|
| 2 | Color-creation, palette and layer hooks are disabled |
| 4 | The tweak is fully disabled, Instagram runs untouched |

The counter resets after a clean launch and whenever a new version is installed.

## InstaNoLG

Turns off Liquid Glass in Instagram. Lives in `NoLG/`, ships as its own dylib and packages
(`nolg-vX.Y.Z` releases), works with or without InstaOled.

| Layer | What it does |
|---|---|
| System design | Reports `UIDesignRequiresCompatibility = YES` for Instagram's bundle (`NSBundle` hook + main info dictionary), which asks iOS for the pre-Liquid Glass design on versions that honour it. |
| Glass effects | `UIVisualEffectView -initWithEffect:` / `-setEffect:`: any `UIGlassEffect` becomes `UIBlurEffectStyleSystemChromeMaterial`; `UIGlassContainerEffect` is dropped. |
| Instagram switches | At launch, scans only Instagram's own binaries for classes whose name hints at glass, config, experiments, gating or launcher settings, and forces their Liquid Glass getters off (`isLiquidGlass…Enabled`, `isSystemDefaultGlassEnabled`…). Getters named `…Disable…` or `…Killswitch…` are forced on instead, and `enableLiquidGlass` becomes a no-op. |

Its safe mode has its own counter (`com.instanolg.safemode`): after 2 failed launches it stops
patching Instagram's switches, after 4 it turns itself off.

Apple announced that `UIDesignRequiresCompatibility` would go away. Where iOS ignores it, the
effect and switch layers still apply, but some system-drawn controls may keep their glass look.

## Known limitations

- **Card outlines** are detected heuristically (rounded, black, smaller than the screen, not media):
  a few rounded containers may get an outline they did not need.
- **System glass** buttons (back, close) are drawn by iOS and keep their look.
- **Liquid Glass** is handled by [InstaNoLG](#instanolg), not by InstaOled.

Found another gray area? Open an issue with a screenshot.

## Building

### GitHub Actions (default)

Every push builds on Linux with a **pinned** Theos, iOS 16.5 SDK and iOS toolchain, and uploads
the dylib and both `.deb` files as workflow artifacts.

### Locally

Requirements: [Theos](https://theos.dev/docs/installation), an iOS SDK in `$THEOS/sdks`, `ldid`,
and on Linux an iOS toolchain.

```sh
export THEOS=~/theos
./build.sh                                              # InstaOled.dylib + rootless .deb
make clean package FINALPACKAGE=1                       # rootful .deb
(cd NoLG && make clean package FINALPACKAGE=1)          # InstaNoLG
```

## Project layout

```
.
├── Sources/
│   ├── Tweak.x                 # entry point: forced dark mode, views, layers, keyboard
│   ├── Hooks/
│   │   ├── ColorCreation.x     # dark grays become black at UIColor creation
│   │   ├── Palette.x           # Instagram's DSPColor palette, IGDS list cells
│   │   ├── Messages.x          # direct messages
│   │   └── Menu.x              # four taps on Home open the menu
│   ├── Menu/
│   │   └── ModsMenu.{h,m}      # the InstaOled sheet (status, mods, credits)
│   └── Core/
│       ├── OLEDManager.{h,m}   # view / layer recoloring logic and class filter
│       ├── IOColor.h           # allocation-free color math and thresholds
│       ├── Mods.{h,m}          # registry of installed hook groups (for the menu)
│       └── SafeMode.{h,m}      # crash-loop protection (shared by both tweaks)
├── NoLG/                       # InstaNoLG tweak
│   ├── Sources/Tweak.x         # system design, glass effects, Instagram switches
│   ├── InstaNoLG.plist
│   ├── control
│   └── Makefile
├── InstaOled.plist             # injection filter (com.burbn.instagram)
├── control                     # package metadata and version
├── Makefile
└── build.sh
```

## Releasing

1. Bump `Version:` in `control` (InstaOled) or `NoLG/control` (InstaNoLG).
2. Merge into `main`, or push a `vX.Y.Z` tag, or run the workflow manually.
3. The workflow publishes `vX.Y.Z` and `nolg-vX.Y.Z` with the dylib and both `.deb` files each.
   An existing tag only gets its files refreshed.

## Troubleshooting

| Problem | What to do |
|---|---|
| Instagram crashes on launch | Relaunch it twice: safe mode kicks in. Then send the crash report (Settings → Privacy & Security → Analytics & Improvements → Analytics Data → `Instagram…`). |
| Some screen is still gray | Open an issue with a screenshot of that screen. |
| Nothing changes at all | Check that the dylib was injected into the IPA you installed, and that it matches the device architecture (arm64). |

## Disclaimer

InstaOled is an independent project. It is not affiliated with, endorsed by or sponsored by
Instagram or Meta Platforms, Inc. *Instagram* is a trademark of its owner. Modifying the app may
go against Instagram's terms of use; use it at your own risk. Never share decrypted IPAs or
personal screenshots publicly.
