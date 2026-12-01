<div align="center">

# InstaOled

**A pure black (OLED) theme for Instagram on iOS — with Liquid Glass turned off.**

Instagram's dark mode is a dark blue-gray (`#0C1014`). InstaOled turns it into true black `#000000`,
so OLED pixels switch off, and brings back classic, solid bars and buttons instead of Liquid Glass.
One dylib, zero settings.

[![Build](https://github.com/userinda12/InstaOled/actions/workflows/build.yml/badge.svg)](https://github.com/userinda12/InstaOled/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/userinda12/InstaOled?filter=v*&label=release)](https://github.com/userinda12/InstaOled/releases/latest)

</div>

---

## Contents

- [Features](#features)
- [Compatibility](#compatibility)
- [Installation](#installation)
- [How it works](#how-it-works)
- [In-app menu](#in-app-menu)
- [Safe mode](#safe-mode)
- [Known limitations](#known-limitations)
- [Building](#building)
- [Project layout](#project-layout)
- [Releasing](#releasing)
- [Troubleshooting](#troubleshooting)
- [Disclaimer](#disclaimer)

## Features

**Black theme**

- **True black everywhere**: feed, profile, settings, notifications, lists, direct messages,
  sticker and photo pickers, sheets, Meta Accounts Center.
- **Forced dark mode** across the whole app, including alerts and menus.
- **Readable DMs**: the thread background is black, received bubbles stay dark gray (`#262626`).
- **Dark keyboard** in every text field.
- **Buttons stay visible**: gray buttons (*Message*, *Following*, *Remove*…) are left untouched.
- **Shapes stay readable**: search bars and black cards get a thin outline on black.

**Liquid Glass off**

- **Classic design** requested from iOS for Instagram.
- **Glass effects** become a regular blur.
- **Instagram's own Liquid Glass switches** are found at launch and turned off, so new Instagram
  builds are covered without a rebuild.

**Everything else**

- **One dylib, always on, zero settings.**
- **In-app menu**: tap **Home four times** to see the version, Instagram compatibility, the active mods and the credits.
- **Standalone**: no Substrate or ElleKit required, ideal for sideloading.
- **Crash-safe**: an automatic [safe mode](#safe-mode) backs off if Instagram fails to launch.

## Compatibility

| | |
|---|---|
| Tested on | Instagram **457.0.0** · iOS **27.2.1** |
| Minimum iOS | 14.0 (Liquid Glass features only matter on iOS 26 and later) |
| Architecture | arm64 |
| Install methods | Sideloaded IPA, rootless jailbreak, rootful jailbreak |

Instagram changes its internals often. Every hook is guarded (it only installs if the class or
method exists), so a newer Instagram build degrades gracefully instead of crashing. The menu tells
you when your Instagram version has not been tested.

## Installation

Download the files from the [latest release](https://github.com/userinda12/InstaOled/releases/latest).

| File | Use |
|---|---|
| `InstaOled_x.y.z.dylib` | Sideloading (no jailbreak) |
| `com.instaoled.tweak_x.y.z_iphoneos-arm64.deb` | Rootless jailbreak (Dopamine, palera1n rootless) |
| `com.instaoled.tweak_x.y.z_iphoneos-arm.deb` | Rootful jailbreak |

### Sideloading (no jailbreak)

1. Get a **decrypted** Instagram IPA.
2. Open it in your signer (Feather, Sideloadly, Esign…) and add `InstaOled_x.y.z.dylib` as a tweak.
   *Injecting Substrate/ElleKit is not needed.*
3. Sign and install, then launch Instagram.

### Jailbroken devices

Install the `.deb` that matches your jailbreak with your package manager (Sileo, Zebra…) or
`dpkg -i`, then restart Instagram.

> Upgrading from a separate *InstaNoLG*, *InstaOledNoGlass* or *InstaBlack* package? Uninstall it
> first: InstaOled 2.0 includes everything.

## How it works

InstaOled hooks the Objective-C runtime directly (Logos `internal` generator), in layers. Each
layer catches what the previous one misses.

### Black theme

| Layer | Source | What it does |
|---|---|---|
| Color creation | `Sources/Hooks/ColorCreation.x` | Any near-neutral gray darker than 13 % brightness (the `#0C1014` background, the `#191C1F` sheets and pickers, and their neighbours) and Meta's dark teal (`#152127`, `#172025`, `#1E272C`) are created as black, alpha kept. Covers almost every screen at once. |
| Design-system palette | `Sources/Hooks/Palette.x` | Instagram's `DSPColor` palette: the dark background value and its *elevated* variant become black at creation. |
| Views | `Sources/Tweak.x` | `-[UIView setBackgroundColor:]`: dark grays up to 20 % brightness on Instagram's own views and public UIKit containers. |
| Layers | `Sources/Tweak.x` | `CALayer` backgrounds and `CAGradientLayer` stops set without going through a view. |
| Special cases | `Sources/Hooks/*.x` | IGDS list cells (Settings), DM containers, keyboard, forced dark mode, outlines for search bars and black cards. |

Guard rails:

- **Neutral grays and Meta's teal only**: accent colors (blues, purples…) are never touched.
- **Brightness thresholds** keep buttons (`#25292E` about 18 %, `#2B3036` about 21 %) and separators visible.
- **Opaque only** for views and layers: translucent scrims and veils are left alone.
- **Excluded**: images, videos, camera, blur and glass views, keyboard, status bar, controls (for layers) and DM bubbles.
- **Hot paths are cheap**: layer and gradient hooks read color components without allocating and
  bail out before any view lookup; class decisions are cached per `Class`.

### Liquid Glass off

Source: `Sources/Hooks/NoLiquidGlass.x`.

| Layer | What it does |
|---|---|
| Classic design | Reports `UIDesignRequiresCompatibility = YES` for Instagram's bundle (`NSBundle` hook + main info dictionary), which asks iOS for the pre-Liquid Glass design on versions that honour it. |
| Glass effects | `UIVisualEffectView -initWithEffect:` / `-setEffect:`: any `UIGlassEffect` becomes `UIBlurEffectStyleSystemChromeMaterial`; `UIGlassContainerEffect` is dropped. |
| Instagram switches | At launch, scans only Instagram's own binaries for classes whose name hints at glass, config, experiments, gating or launcher settings, and forces their Liquid Glass getters off (`isLiquidGlass…Enabled`, `isSystemDefaultGlassEnabled`…). Getters named `…Disable…` or `…Killswitch…` are forced on instead, and `enableLiquidGlass` becomes a no-op. |

The scan only reads class *names* for filtering and only walks the method lists of matching
classes, so it stays fast even with Instagram's ~60 000 classes.

## In-app menu

Tap the **Home** tab four times in a row (less than half a second between taps) to open the
InstaOled sheet, with a light haptic tap:

| Section | Content |
|---|---|
| Status | InstaOled version, Instagram version (green when tested, orange with a warning otherwise), safe-mode state |
| Black theme | Every theme hook group, with a check mark when it is actually installed on this device |
| Liquid Glass off | Classic design, glass effects, and how many Instagram glass switches were turned off |
| Credits | Author, tools, link to this repository |

The Home tab is detected structurally (first fifth of the bottom tab bar, last fifth in
right-to-left languages), so it keeps working when Instagram renames its tab bar classes.

## Safe mode

If Instagram crashes within 15 seconds of launching several times in a row, InstaOled backs off
on its own:

| Failed launches in a row | Effect |
|---|---|
| 2 | Color-creation, palette, layer and glass-switch hooks are disabled |
| 4 | The tweak is fully disabled, Instagram runs untouched |

The counter resets after a clean launch and whenever a new version is installed. The menu shows
the current state.

## Known limitations

- **Card outlines** are detected heuristically (rounded, black, smaller than the screen, not media):
  a few rounded containers may get an outline they did not need.
- **Classic design**: Apple announced that `UIDesignRequiresCompatibility` would go away. Where iOS
  ignores it, the effect and switch layers still apply, but some system-drawn controls (back,
  close) may keep their glass look.
- Glass drawn by Instagram with custom shaders (not `UIGlassEffect`) is only removed if it sits
  behind one of Instagram's switches.

Found a gray or glassy area? Open an issue with a screenshot.

## Building

### GitHub Actions (default)

Every push builds on Linux with a **pinned** Theos, iOS 16.5 SDK and iOS toolchain, and uploads
the dylib and both `.deb` files as workflow artifacts.

### Locally

Requirements: [Theos](https://theos.dev/docs/installation), an iOS SDK in `$THEOS/sdks`, `ldid`,
and on Linux an iOS toolchain.

```sh
export THEOS=~/theos
./build.sh                              # InstaOled.dylib + rootless .deb
make clean package FINALPACKAGE=1       # rootful .deb
```

## Project layout

```
.
├── Sources/
│   ├── Tweak.x                 # entry point: forced dark mode, views, layers, keyboard, outlines
│   ├── Hooks/
│   │   ├── ColorCreation.x     # dark grays become black at UIColor creation
│   │   ├── Palette.x           # Instagram's DSPColor palette, IGDS list cells
│   │   ├── Messages.x          # direct messages
│   │   ├── NoLiquidGlass.x     # classic design, glass effects, Instagram glass switches
│   │   └── Menu.x              # four taps on Home open the menu
│   ├── Menu/
│   │   └── ModsMenu.{h,m}      # the InstaOled sheet (status, mods, credits)
│   └── Core/
│       ├── OLEDManager.{h,m}   # view / layer recoloring logic, class filter, outlines
│       ├── IOColor.h           # allocation-free color math and thresholds
│       ├── Mods.{h,m}          # registry of installed hook groups (for the menu)
│       └── SafeMode.{h,m}      # crash-loop protection
├── InstaOled.plist             # injection filter (com.burbn.instagram)
├── control                     # package metadata and version
├── Makefile
└── build.sh
```

## Releasing

1. Bump `Version:` in `control`.
2. Merge into `main`, or push a `vX.Y.Z` tag, or run the workflow manually.
3. The workflow publishes the `vX.Y.Z` release with the dylib and both `.deb` files.
   An existing tag only gets its files refreshed.

## Troubleshooting

| Problem | What to do |
|---|---|
| Instagram crashes on launch | Relaunch it twice: safe mode kicks in. Then send the crash report (Settings → Privacy & Security → Analytics & Improvements → Analytics Data → `Instagram…`). |
| Some screen is still gray or glassy | Open an issue with a screenshot of that screen. |
| The menu does not open | Tap Home four times quickly; check the Instagram version shown once it opens. |
| Nothing changes at all | Check that the dylib was injected into the IPA you installed, and that it matches the device architecture (arm64). |

## Disclaimer

InstaOled is an independent project. It is not affiliated with, endorsed by or sponsored by
Instagram, Meta Platforms, Inc. or Apple Inc. *Instagram* and *Liquid Glass* are trademarks of
their respective owners. Modifying the app may go against Instagram's terms of use; use it at
your own risk. Never share decrypted IPAs or personal screenshots publicly.
