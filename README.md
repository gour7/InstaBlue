<div align="center">

# InstaOled

**A pure black (OLED) theme for Instagram on iOS.**

Instagram's dark mode is a dark blue-gray (`#0C1014`). InstaOled turns it into true black `#000000`,
so OLED pixels switch off: deeper contrast, less glare at night and a little battery saved.

[![Build](https://github.com/userinda12/InstaOled/actions/workflows/build.yml/badge.svg)](https://github.com/userinda12/InstaOled/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/userinda12/InstaOled?filter=v*&label=release)](https://github.com/userinda12/InstaOled/releases/latest)

</div>

---

> Want to turn off Liquid Glass too? See **[InstaNoLG](https://github.com/userinda12/InstaNoLG)**.
> The two tweaks are independent and can be installed together.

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

- **True black everywhere**: feed, profile, settings, notifications, lists, direct messages.
- **Forced dark mode** across the whole app, including alerts and menus.
- **Readable DMs**: the thread background is black, received bubbles stay a very dark gray.
- **Dark keyboard** in every text field.
- **Buttons stay visible**: gray buttons (*Message*, *Following*, *Remove*…) are left untouched.
- **Search bars keep their shape**: a thin outline keeps them visible once their background turns black.
- **Always on, zero settings.**
- **In-app menu**: tap **Home four times** to see the version, the active mods and the credits.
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
`dpkg -i`, then respring or restart Instagram.

> Upgrading from a build named *InstaBlack* (`com.instablack.tweak`)? Uninstall it first.

## How it works

InstaOled hooks the Objective-C runtime directly (Logos `internal` generator), in layers. Each
layer catches what the previous one misses:

| Layer | Source | What it does |
|---|---|---|
| Color creation | `Sources/Hooks/ColorCreation.x` | Any near-neutral gray darker than 13 % brightness (the `#0C1014` background, the `#191C1F` sheets and pickers, and their neighbours) is created as black, alpha kept. Covers almost every screen at once. |
| Design-system palette | `Sources/Hooks/Palette.x` | Instagram's `DSPColor` palette: the dark background value and its *elevated* variant become black at creation. |
| Views | `Sources/Tweak.x` | `-[UIView setBackgroundColor:]`: dark grays up to 20 % brightness on Instagram's own views and public UIKit containers. |
| Layers | `Sources/Tweak.x` | `CALayer` backgrounds and `CAGradientLayer` stops set without going through a view. |
| Special cases | `Sources/Hooks/*.x` | IGDS list cells (Settings), DM containers, keyboard, forced dark mode, search bar outlines. |

Guard rails:

- **Neutral only**: colors whose components differ by more than 0.06 (accents, blues, purples…) are never touched.
- **Brightness thresholds** keep buttons (`#25292E` about 18 %, `#2B3036` about 21 %) visible.
- **Opaque only** for views and layers: translucent scrims and veils are left alone.
- **Excluded**: images, videos, camera, blur and glass views, keyboard, status bar, controls (for layers) and DM bubbles.
- **Hot paths are cheap**: layer and gradient hooks read color components without allocating and
  bail out before any view lookup; class decisions are cached per `Class`.

## In-app menu

Tap the **Home** tab four times in a row (less than half a second between taps) to open the
InstaOled sheet:

| Section | Content |
|---|---|
| Status | InstaOled version and safe-mode state |
| Active mods | Every hook group, with a check mark when it is actually installed on this device |
| Companion tweaks | Whether [InstaNoLG](https://github.com/userinda12/InstaNoLG) is loaded (tap to open its page) |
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

## Known limitations

- **Meta Accounts Center** (*Accounts Center* screens) keeps its blue-gray background.
- **Cards inside black sheets** (for example tips in the sticker picker) lose their edge: only
  search bars get an outline.
- **System glass** buttons (back, close) are drawn by iOS and keep their look.
- **Liquid Glass** is out of scope here: use [InstaNoLG](https://github.com/userinda12/InstaNoLG) alongside InstaOled.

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
| Some screen is still gray | Open an issue with a screenshot of that screen. |
| Nothing changes at all | Check that the dylib was injected into the IPA you installed, and that it matches the device architecture (arm64). |

## Disclaimer

InstaOled is an independent project. It is not affiliated with, endorsed by or sponsored by
Instagram or Meta Platforms, Inc. *Instagram* is a trademark of its owner. Modifying the app may
go against Instagram's terms of use; use it at your own risk. Never share decrypted IPAs or
personal screenshots publicly.
