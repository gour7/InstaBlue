<div align="center">

# InstaOled

**A pure black (OLED) theme for Instagram on iOS — and an optional switch to turn off Liquid Glass.**

Instagram's dark mode is a dark blue-gray (`#0C1014`). InstaOled turns it into true black `#000000`,
so OLED pixels switch off: deeper contrast, less glare at night and a little battery saved.

[![Build](https://github.com/userinda12/InstaOled/actions/workflows/build.yml/badge.svg)](https://github.com/userinda12/InstaOled/actions/workflows/build.yml)
[![InstaOled](https://img.shields.io/github/v/release/userinda12/InstaOled?filter=v*&label=InstaOled)](https://github.com/userinda12/InstaOled/releases?q=InstaOled&expanded=true)
[![InstaOledNoGlass](https://img.shields.io/github/v/release/userinda12/InstaOled?filter=noglass-v*&label=InstaOledNoGlass)](https://github.com/userinda12/InstaOled/releases?q=NoGlass&expanded=true)

</div>

---

## Two tweaks, one repository

| Tweak | What it does | Release tags |
|---|---|---|
| **InstaOled** | Pure black theme | `vX.Y.Z` |
| **InstaOledNoGlass** | Turns off Liquid Glass everywhere in Instagram | `noglass-vX.Y.Z` |

Each one is a standalone dylib with its own `.deb` packages. Install either, or both: they hook
different methods, define no Objective-C classes and keep separate safe-mode counters, so they
never get in each other's way.

## Contents

- [Features](#features)
- [Compatibility](#compatibility)
- [Installation](#installation)
- [How it works](#how-it-works)
- [Safe mode](#safe-mode)
- [Diagnostic tool](#diagnostic-tool)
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
- **Buttons stay visible**: gray buttons (*Message*, *Following*, *Remove*…) and input fields are left untouched.
- **Always on, zero settings.**
- **Standalone dylib**: no Substrate or ElleKit required, ideal for sideloading.
- **Crash-safe**: an automatic [safe mode](#safe-mode) disables risky hooks if Instagram fails to launch.

### InstaOledNoGlass

- **System design**: opts Instagram into the pre-Liquid Glass design (`UIDesignRequiresCompatibility`)
  on iOS versions that still honour it.
- **Glass effects**: every `UIGlassEffect` becomes a regular material blur; glass container effects are dropped.
- **Instagram's switches**: its own Liquid Glass flags (`isLiquidGlass…Enabled`, `isSystemDefaultGlassEnabled`,
  `enableLiquidGlass`…) are discovered at runtime and forced off, so newer Instagram builds are covered without a rebuild.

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
`vX.Y.Z` for InstaOled, `noglass-vX.Y.Z` for InstaOledNoGlass.

| File | Use |
|---|---|
| `InstaOled_x.y.z.dylib` · `InstaOledNoGlass_x.y.z.dylib` | Sideloading (no jailbreak) |
| `com.instaoled.tweak_…_iphoneos-arm64.deb` · `com.instaoled.noglass_…_iphoneos-arm64.deb` | Rootless jailbreak (Dopamine, palera1n rootless) |
| `com.instaoled.tweak_…_iphoneos-arm.deb` · `com.instaoled.noglass_…_iphoneos-arm.deb` | Rootful jailbreak |

### Sideloading (no jailbreak)

1. Get a **decrypted** Instagram IPA.
2. Open it in your signer (Feather, Sideloadly, Esign…), add `InstaOled_x.y.z.dylib` and/or
   `InstaOledNoGlass_x.y.z.dylib` as tweaks.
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
| Color creation | `Sources/Hooks/ColorCreation.x` | Any near-neutral gray darker than 10 % brightness (`#0C1014` and neighbours) is created as black, alpha kept. Covers almost every screen at once. |
| Design-system palette | `Sources/Hooks/Palette.x` | Instagram's `DSPColor` palette: the dark background value and its *elevated* variant become black at creation. |
| Views | `Sources/Tweak.x` | `-[UIView setBackgroundColor:]`: dark grays up to 20 % brightness on Instagram's own views and public UIKit containers. |
| Layers | `Sources/Tweak.x` | `CALayer` backgrounds and `CAGradientLayer` stops set without going through a view. |
| Special cases | `Sources/Hooks/*.x` | IGDS list cells (Settings), DM containers, keyboard, forced dark mode. |

Guard rails:

- **Neutral only**: colors whose components differ by more than 0.06 (accents, blues, purples…) are never touched.
- **Brightness thresholds** keep buttons (`#25292E`, about 18 %) and elevated surfaces visible.
- **Opaque only** for views and layers: translucent scrims and veils are left alone.
- **Excluded**: images, videos, camera, blur and glass views, keyboard, status bar, controls (for layers) and DM bubbles.
- **Hot paths are cheap**: layer and gradient hooks read color components without allocating and
  bail out before any view lookup; class decisions are cached per `Class`.

## Safe mode

If Instagram crashes within 15 seconds of launching several times in a row, InstaOled backs off
on its own:

| Failed launches in a row | Effect |
|---|---|
| 2 | Color-creation, palette and layer hooks are disabled |
| 4 | The tweak is fully disabled, Instagram runs untouched |

The counter resets after a clean launch and whenever a new version is installed. InstaOledNoGlass
has its own counter: at 2 failed launches it stops patching Instagram's switches (system design and
effect hooks stay), at 4 it turns itself off.

## Diagnostic tool

`tools/dump/` contains **InstaOledDump**, a separate dylib to inject *temporarily* next to
InstaOled (release `dump-vX.Y.Z`). It is what made the color hooks possible without a decrypted
binary.

- **On launch**: lists Instagram's classes related to colors, theme, tab bar, glass, internal
  switches and the Meta Accounts Center (methods and properties), plus every class name, then
  opens the share sheet with `classes-….txt`.
- **Three-finger long press**: dumps the current screen (view tree with frames, view and layer
  background colors) to `screen-….txt`, to pinpoint any area that is still gray.

Files are also saved in `Documents/InstaOledDump/`. Remove the tool once you have the files.

## Known limitations

- **Meta Accounts Center** (*Accounts Center* screens) keeps its blue-gray background.
- **Elevated surfaces in DMs** (photo picker header, sticker categories, sticker/GIF bar) stay dark gray:
  they share their brightness range with input fields and buttons, so they need exact values from a screen dump.
- **System glass** buttons (back, close) are drawn by iOS and keep their look.
- **InstaOledNoGlass on recent iOS**: Apple announced that `UIDesignRequiresCompatibility` would go away;
  where iOS ignores it, the effect and Instagram-switch layers still apply, but some system-drawn
  controls may keep their glass look.

Found another gray area? Open an issue with a screenshot and, ideally, a `screen-….txt` dump.

## Building

### GitHub Actions (default)

Every push builds on Linux with a **pinned** Theos, iOS 16.5 SDK and iOS toolchain, and uploads
the dylib, both `.deb` files and the diagnostic tool as workflow artifacts.

### Locally

Requirements: [Theos](https://theos.dev/docs/installation), an iOS SDK in `$THEOS/sdks`, `ldid`,
and on Linux an iOS toolchain.

```sh
export THEOS=~/theos
./build.sh                                              # InstaOled.dylib + rootless .deb
make clean package FINALPACKAGE=1                       # rootful .deb
(cd NoGlass && make clean package FINALPACKAGE=1)       # InstaOledNoGlass
(cd tools/dump && make clean all FINALPACKAGE=1)        # diagnostic tool
```

## Project layout

```
.
├── Sources/
│   ├── Tweak.x                 # entry point: forced dark mode, views, layers, keyboard
│   ├── Hooks/
│   │   ├── ColorCreation.x     # dark grays become black at UIColor creation
│   │   ├── Palette.x           # Instagram's DSPColor palette, IGDS list cells
│   │   └── Messages.x          # direct messages
│   └── Core/
│       ├── OLEDManager.{h,m}   # view / layer recoloring logic and class filter
│       ├── IOColor.h           # allocation-free color math and thresholds
│       └── SafeMode.{h,m}      # crash-loop protection (shared by both tweaks)
├── NoGlass/                    # InstaOledNoGlass tweak
│   ├── Sources/NoGlass.x
│   ├── InstaOledNoGlass.plist
│   ├── control
│   └── Makefile
├── tools/dump/                 # InstaOledDump diagnostic tool
├── InstaOled.plist             # injection filter (com.burbn.instagram)
├── control                     # package metadata and version
├── Makefile
└── build.sh
```

## Releasing

1. Bump `Version:` in `control` (InstaOled), `NoGlass/control` (InstaOledNoGlass) or
   `tools/dump/control` (diagnostic tool).
2. Merge into `main`, or push a `vX.Y.Z` tag, or run the workflow manually.
3. The workflow publishes `vX.Y.Z`, `noglass-vX.Y.Z` and `dump-vX.Y.Z` with their files attached.
   An existing tag only gets its files refreshed.

## Troubleshooting

| Problem | What to do |
|---|---|
| Instagram crashes on launch | Relaunch it twice: safe mode kicks in. Then send the crash report (Settings → Privacy & Security → Analytics & Improvements → Analytics Data → `Instagram…`). |
| Some screen is still gray | Inject InstaOledDump, long-press with three fingers on that screen and share `screen-….txt` in an issue. |
| Nothing changes at all | Check that the dylib was injected into the IPA you installed, and that it matches the device architecture (arm64). |

## Disclaimer

InstaOled is an independent project. It is not affiliated with, endorsed by or sponsored by
Instagram or Meta Platforms, Inc. *Instagram* is a trademark of its owner. Modifying the app may
go against Instagram's terms of use; use it at your own risk. Never share decrypted IPAs or
personal screenshots publicly.
