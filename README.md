<div align="center">

# InstaBlue

**Pure black theme, Liquid Glass off and quality-of-life tweaks for Instagram on iOS.**

Instagram's dark mode is a dark blue-gray (`#0C1014`). InstaBlue turns it into true black `#000000`,
so OLED pixels switch off, brings back classic bars and buttons instead of Liquid Glass, and adds a
few small comforts. One dylib, sensible defaults, every feature switchable from an in-app menu.

[![Build](https://github.com/gour7/InstaBlue/actions/workflows/build.yml/badge.svg)](https://github.com/gour7/InstaBlue/actions/workflows/build.yml)
[![Latest release](https://img.shields.io/github/v/release/gour7/InstaBlue?filter=v*&label=release)](https://github.com/gour7/InstaBlue/releases/latest)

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
- [License](#license)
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

- **Glass effects** become a regular blur.
- **Instagram's own Liquid Glass options** are turned off (can be switched off separately).

**Feed & tools**

- **Hide ads** (feed, stories, between Reels, search), **hide suggestions** (suggested accounts and suggestion units), **hide Threads**
  and **hide Facebook posts** (cross-posting and Facebook promotions), each with its own switch.
- **Classic blue accent**: Instagram's indigo buttons and links (`#4A5DF6`) become the classic
  Instagram blue `#0095F6`.
- **Copy any text**: long-press a caption, bio or comment with **two fingers** to copy it.

**Sideloading**

- **Stay logged in**: a keychain fix for re-signed IPAs, so Instagram no longer asks you to log in
  again at every launch. Does nothing when the original signature is kept (jailbreak).
- **Sideload fix**: a re-signed App Store IPA is no longer taken for an expired TestFlight beta,
  so Instagram stops showing its "update the beta" screen and closing after login. Missing app
  group folders are replaced by a private one, so Instagram does not crash after login.

**Extras** (off by default, switch them on in the menu)

- **Keep screen awake** while Instagram is open, even after a video ends.
- **Faster animations**: transitions play 1.5x faster.
- **No haptics**: turns off Instagram's vibrations.
- **Hide Meta AI**: hides Meta AI buttons, shortcuts and bars.

**Everything else**

- **One dylib** with sensible defaults: black theme and Liquid Glass off are on, extras are off.
- **In-app menu**: tap **Home three times** (or long-press anywhere with **three fingers**) to switch features, check Instagram compatibility, see the active hooks and the credits.
- **Recovery**: *Turn everything off* and *Reset to defaults* in the menu, reachable from any screen.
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

Download the files from the [latest release](https://github.com/gour7/InstaBlue/releases/latest).

| File | Use |
|---|---|
| `InstaBlue_x.y.z.dylib` | Sideloading (no jailbreak) |
| `com.instablue.tweak_x.y.z_iphoneos-arm64.deb` | Rootless jailbreak (Dopamine, palera1n rootless) |
| `com.instablue.tweak_x.y.z_iphoneos-arm.deb` | Rootful jailbreak |

### Sideloading (no jailbreak)

1. Get a **decrypted** Instagram IPA.
2. Open it in your signer (Feather, Sideloadly, Esign…) and add `InstaBlue_x.y.z.dylib` as a tweak.
   *Injecting Substrate/ElleKit is not needed.*
3. Sign and install, then launch Instagram.

### Jailbroken devices

Install the `.deb` that matches your jailbreak with your package manager (Sileo, Zebra…) or
`dpkg -i`, then restart Instagram.

> **Upgrading from InstaOled, InstaNoLG or InstaBlack?** On a jailbreak, the InstaBlue package
> replaces them automatically. When sideloading, remove the old dylib from the IPA: InstaBlue
> includes everything.

## How it works

InstaBlue hooks the Objective-C runtime directly (Logos `internal` generator), in layers. Each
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
- **Main app only**: InstaBlue checks the exact bundle identifier and refuses to run inside
  Instagram's app extensions, even if a signer injected it there.

### Liquid Glass off

Source: `Sources/Hooks/NoLiquidGlass.x`. Deliberately narrow, so it cannot interfere with anything
else in Instagram.

| Layer | What it does |
|---|---|
| Glass effects | `UIVisualEffectView -initWithEffect:` / `-setEffect:`: any `UIGlassEffect` becomes `UIBlurEffectStyleSystemChromeMaterial`; `UIGlassContainerEffect` is dropped. |
| Instagram glass options (optional) | BOOL getters about Liquid Glass are forced to `NO`, and only on `IGDSLauncherConfig` (getters known from Instagram 457) and on classes whose own name contains `LiquidGlass`. A getter is only patched if the class implements it itself; nothing is ever forced to `YES`. |

InstaBlue never modifies Instagram's `Info.plist`, never scans Instagram's configuration or
experiment classes and never touches account or network logic (the optional *Sideload fix* below only changes what the
app sees of its own receipt and provisioning profile). (Version 3.0.0 did patch
the `Info.plist` in memory and scanned every configuration class; on a TestFlight build this
made Instagram show its "update the beta" screen, so both were removed in 3.1.0.)

### Feed filter

Source: `Sources/Hooks/FeedFilter.x`.

Instagram's lists are built with IGListKit (open source). Each list asks its data source for its
objects through `-objectsForListAdapter:`. When a data source is attached to an `IGListAdapter`,
InstaBlue wraps that method once per class and drops unwanted objects from the returned array,
before IGListKit diffs or displays anything, so the list stays consistent (no blank gaps).

Objects are recognised by their class name, with rules checked against Instagram 457's class list:

| Switch | Matches | Classes |
|---|---|---|
| Hide ads | `IGAd…Item` / `IGAd…Wrapper` models, anything `…Sponsored…`, Reels ad units (`IGSundialAds…ItemModel` / `…CellModel`, ad-for-ad), models whose `isSponsored` / `isAd` getter returns YES | 88 |
| Hide suggestions | `…Netego…` units (Instagram's name for injected suggestion units), `…SuggestedUser…`, `…SuggestedAccount…`, *Suggested for you* on profiles (`IGProfileChainingModel`, `IGUserChaining…`) | 281 |
| Hide Threads | Threads / Barcelona feed units, cards and upsells | 85 |
| Hide Facebook posts | Facebook cross-posting and Facebook promotion units (never account, audience or privacy models) | 74 |

Changes apply the next time a list refreshes; the menu shows how many objects each switch removed.

Coverage: home feed, profiles, search, Reels and the other screens built with IGListKit. Suggested
*posts* that use the same model as regular posts cannot be told apart and stay.

### Ad insertion off (stories, between Reels)

Source: `Sources/Hooks/AdInsertion.m`.

Ads that are not part of a list — in stories, and the "instream" ads between Reels swipes — are
added by dedicated insertion components whose names say so (`IGStoryAdInsertionDataSource`,
`IGSundialFeedInstreamAds…`, `IGMainFeedAdInsertion…`, `IGSearchTopSerpAdInsertion…`: 32 classes in
Instagram 457). In those classes only, BOOL methods that ask whether to insert or show an ad
(`should…`, `can…`, `is…`, `has…` with `Ad`, `Insert`, `Eligible`, `Enabled`, `Show`…) answer `NO`.
No other class is touched, and no method that returns anything but a BOOL. Suggested-user cards
between stories (`IGStorySUMidcardInjectionHelper`) follow *Hide suggestions*.

This part is installed at launch: changing *Hide ads* or *Hide suggestions* applies to stories and
Reels after restarting Instagram. The menu shows how many insertion checks were turned off.

### Classic blue accent and copy text

- `Sources/Hooks/ColorCreation.x`: colors with a hue of 222°–245° that are saturated and bright
  enough to be an accent are created in the classic blue hue (203.7°), keeping their brightness,
  so links stay lighter than buttons. Facebook blue, Meta links, purples and the verified badge are
  outside that range.
- `Sources/Hooks/CopyText.x`: a two-finger long press reads the text under the fingers (UIKit labels
  and text views, or Instagram's text views through their accessibility label), copies it and shows
  a short *Copied* confirmation.

### Stay logged in (keychain fix)

Source: `Sources/Hooks/KeychainFix.m`, `Sources/Core/IORebind.m`.

Instagram stores its session in the keychain under access groups of Meta's team. A re-signed IPA
runs under your team, so those groups are not in its entitlements: every keychain read or write
fails and Instagram asks you to log in again at each launch (this happens with any re-signed IPA,
with or without tweaks).

- InstaBlue reads the app's own team prefix once, from a throw-away probe item.
- `SecItemAdd`, `SecItemCopyMatching`, `SecItemUpdate` and `SecItemDelete` are rebound in
  Instagram's own binaries only (a small symbol-rebinding routine, Security has no Objective-C
  entry point). When a request names an access group of **another** team, that group is removed
  so iOS uses the app's default group.
- With the original signature the prefixes match and requests go through untouched.
- After installing, log in once more: the session is then kept across launches. The menu shows
  the detected team and how many requests were redirected.

### Sideload fix

Source: `Sources/Hooks/SideloadFix.x`.

iOS gives every app installed outside the App Store a receipt URL ending in `sandboxReceipt`, the
name TestFlight builds use, and a re-signed IPA carries an `embedded.mobileprovision` file that App
Store builds never have. Instagram then takes a sideloaded App Store IPA for an expired beta: after
login it shows its "update the beta" screen and closes (with or without tweaks).

- `-[NSBundle appStoreReceiptURL]` keeps its folder but ends in `receipt` instead of `sandboxReceipt`.
- Lookups of the main bundle's `embedded.mobileprovision` (`NSBundle`, `NSFileManager`, `NSData`)
  answer "not found". Nothing is written or deleted on disk.
- `-[NSFileManager containerURLForSecurityApplicationGroupIdentifier:]`: when iOS has no
  container for one of Meta's app groups (the re-signed app does not own it), a folder in the
  app's own `Library/InstaBlueAppGroups/` is returned instead of nil, which Instagram does not
  expect and crashes on.
- On by default; the menu shows how many checks were answered and app groups replaced. Needs a
  restart.

### Extras

Source: `Sources/Hooks/Extras.x`. They only rely on public UIKit behaviour.

| Feature | How |
|---|---|
| Keep screen awake | `idleTimerDisabled` on activation; `-[UIApplication setIdleTimerDisabled:]` keeps it on when Instagram tries to turn it off. Applies live. |
| Faster animations | Window layer `speed` set to 1.5 on every window. Applies live. |
| No haptics | `UIImpactFeedbackGenerator`, `UISelectionFeedbackGenerator` and `UINotificationFeedbackGenerator` become silent (the menu's own tap still plays). Applies live. |
| Hide Meta AI | Views whose class is a Meta AI entry point (`…MetaAI…` + `Button`, `Shortcut`, `Bar`, `Composer`, `Donut`, `EntryPoint`, `Pill`, `Chip`) are hidden and stay hidden. Applies to screens opened afterwards. |

Preferences are stored in Instagram's sandbox (`com.instablue.prefs`). The black theme and
Liquid Glass switches apply after restarting Instagram.

## In-app menu

Two ways to open the InstaBlue sheet (with a light haptic tap):

- tap the **Home** tab three times in a row (less than half a second between taps);
- **long-press anywhere with three fingers** for one second. This works on every screen, even a
  full-screen message without the tab bar, so features can always be turned off.

| Section | Content |
|---|---|
| Status | InstaBlue version, Instagram version (green when tested, orange with a warning otherwise), safe-mode state |
| Features | A switch for each feature: black theme, Liquid Glass off, Instagram glass options, classic blue accent, hide ads, hide suggestions, hide Threads, hide Facebook posts, copy any text, stay logged in, keep screen awake, faster animations, no haptics, hide Meta AI |
| Black theme · active hooks | Every theme hook group, with a check mark when it is actually installed on this device |
| Recovery | *Turn everything off* (every feature off, restart Instagram) and *Reset to defaults* |
| Liquid Glass off · active hooks | Glass effects, and how many Instagram glass options were turned off |
| Feed & tools · active hooks | Feed filter (objects removed per switch), ad insertion (checks turned off), copy text |
| Sideloading · active hooks | Keychain fix status: detected team and number of redirected keychain requests |
| Credits | Author, tools, link to this repository |

The Home tab is detected structurally (first fifth of the bottom tab bar, last fifth in
right-to-left languages), so it keeps working when Instagram renames its tab bar classes.

## Safe mode

If Instagram crashes within 15 seconds of launching several times in a row, InstaBlue backs off
on its own:

| Failed launches in a row | Effect |
|---|---|
| 2 | Color-creation, palette, layer, Instagram glass-option, feed-filter and ad-insertion hooks are disabled |
| 4 | The tweak is fully disabled, Instagram runs untouched |

The counter resets after a clean launch and whenever a new version is installed. The menu shows
the current state.

Safe mode only sees crashes. If Instagram opens but behaves oddly (a blocking screen, a feature
that misbehaves), long-press with three fingers, tap **Turn everything off** and restart Instagram.

## Known limitations

- **Card outlines** are detected heuristically (rounded, black, smaller than the screen, not media):
  a few rounded containers may get an outline they did not need.
- **System glass controls** (back, close) are drawn by iOS and may keep their glass look.
- Glass drawn by Instagram with custom shaders (not `UIGlassEffect`) is only removed if it sits
  behind one of Instagram's Liquid Glass options.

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
./build.sh                              # InstaBlue.dylib + rootless .deb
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
│   │   ├── NoLiquidGlass.x     # glass effects, Instagram Liquid Glass options
│   │   ├── Extras.x            # keep awake, faster animations, no haptics, hide Meta AI
│   │   ├── KeychainFix.m       # stay logged in with a re-signed IPA
│   │   ├── SideloadFix.x       # re-signed IPA not taken for an expired beta
│   │   ├── FeedFilter.x        # hide ads, suggestions, Threads, Facebook units
│   │   ├── AdInsertion.m       # ads in stories and between Reels
│   │   ├── CopyText.x          # two-finger long press copies text
│   │   └── Menu.x              # three taps on Home open the menu
│   ├── Menu/
│   │   └── ModsMenu.{h,m}      # the InstaBlue sheet (status, feature switches, hooks, credits)
│   └── Core/
│       ├── OLEDManager.{h,m}   # view / layer recoloring logic, class filter, outlines
│       ├── IOColor.h           # allocation-free color math and thresholds
│       ├── Mods.{h,m}          # registry of installed hook groups (for the menu)
│       ├── Prefs.{h,m}         # feature switches (com.instablue.prefs)
│       ├── Extras.h            # helpers shared with the extras
│       ├── IOEnv.h             # main-app-only check
│       ├── IORebind.{h,m}      # C-function rebinding (used by the keychain fix)
│       └── SafeMode.{h,m}      # crash-loop protection
├── InstaBlue.plist             # injection filter (com.burbn.instagram)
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
| Instagram shows "update the beta" and closes after login | Make sure *Sideload fix* is on (menu; it is turned off by *Turn everything off*), restart Instagram and log in again. Use an IPA of the App Store version, not of a TestFlight beta. |
| Instagram shows another blocking screen | Long-press with three fingers, tap **Turn everything off**, restart Instagram, then re-enable features one by one. |
| Instagram asks to log in at every launch | Make sure *Stay logged in* is on (menu), restart Instagram and log in once more. |
| Instagram crashes on launch | Relaunch it twice: safe mode kicks in. Then send the crash report (Settings → Privacy & Security → Analytics & Improvements → Analytics Data → `Instagram…`). |
| Some screen is still gray or glassy | Open an issue with a screenshot of that screen. |
| The menu does not open | Tap Home three times quickly; check the Instagram version shown once it opens. |
| The feed looks wrong after hiding units | Turn the matching *Hide…* switch off in the menu and send a screenshot in an issue. |
| A feature switch has no effect | The black theme and Liquid Glass switches need an Instagram restart; Hide Meta AI applies to screens opened afterwards. |
| Nothing changes at all | Check that the dylib was injected into the IPA you installed, and that it matches the device architecture (arm64). |

## License

InstaBlue's source code is released under the [MIT License](LICENSE). It covers this repository's
code only, not Instagram.

## Disclaimer

InstaBlue is an independent project. It is not affiliated with, endorsed by or sponsored by
Instagram, Meta Platforms, Inc. or Apple Inc. *Instagram* and *Liquid Glass* are trademarks of
their respective owners. Modifying the app may go against Instagram's terms of use; use it at
your own risk. Never share decrypted IPAs or personal screenshots publicly.
