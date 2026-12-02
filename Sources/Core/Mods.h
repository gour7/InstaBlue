#import <Foundation/Foundation.h>

// Registry of the hook groups that were actually installed, for the in-app menu.
typedef NS_ENUM(NSInteger, IOMod) {
    // Black theme
    IOModForcedDark = 0,   // forced dark mode on every window
    IOModViewRemap,        // dark-gray view backgrounds -> black
    IOModColorCreation,    // dark grays become black when a UIColor is created
    IOModPalette,          // Instagram's DSPColor palette
    IOModListCells,        // IGDS list cells (Settings)
    IOModLayers,           // CALayer backgrounds and CAGradientLayer stops
    IOModMessages,         // direct messages containers
    IOModKeyboard,         // dark keyboard
    IOModSearchOutline,    // thin outline around search bars
    IOModCardOutline,      // thin outline around black cards
    IOModAccent,           // indigo accent -> classic blue
    // Liquid Glass off
    IOModGlassEffects,     // UIGlassEffect -> blur
    IOModGlassSwitches,    // Instagram's own Liquid Glass switches
    // Feed and tools
    IOModFeedFilter,       // ads, suggestions, Threads, Facebook removed from lists
    IOModAdInsertion,      // stories / Reels / feed / search ad insertion checks answer NO
    IOModCopyText,         // two-finger long press copies text
    // Sideloading
    IOModKeychainFix,      // keychain access groups of re-signed IPAs
    IOModSideloadFix,      // receipt and provisioning profile look like an App Store build
    IOModCount
};

static const IOMod IOModFirstGlass = IOModGlassEffects;
static const IOMod IOModFirstFeed = IOModFeedFilter;
static const IOMod IOModFirstSideload = IOModKeychainFix;

void IOModMark(IOMod mod);
BOOL IOModIsActive(IOMod mod);
void IOModSetCount(IOMod mod, NSUInteger count);   // optional number shown in the detail line
NSString *IOModTitle(IOMod mod);
NSString *IOModDetail(IOMod mod);
