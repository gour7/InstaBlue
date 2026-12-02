#import "Mods.h"

unsigned IOKeychainFixRewrites(void);
unsigned IOFeedFilterRemoved(NSUInteger index);
unsigned IOAdInsertionPatched(void);
unsigned IOSideloadFixHidden(void);
unsigned IOSideloadFixGroups(void);
NSString *IOKeychainFixTeam(void);

static BOOL sActive[IOModCount];
static NSUInteger sCount[IOModCount];

void IOModMark(IOMod mod) {
    if (mod >= 0 && mod < IOModCount) sActive[mod] = YES;
}

BOOL IOModIsActive(IOMod mod) {
    return mod >= 0 && mod < IOModCount && sActive[mod];
}

void IOModSetCount(IOMod mod, NSUInteger count) {
    if (mod >= 0 && mod < IOModCount) sCount[mod] = count;
}

NSString *IOModTitle(IOMod mod) {
    switch (mod) {
        case IOModForcedDark:    return @"Forced dark mode";
        case IOModViewRemap:     return @"Black backgrounds";
        case IOModColorCreation: return @"Black at color creation";
        case IOModPalette:       return @"Instagram palette";
        case IOModListCells:     return @"Settings lists";
        case IOModLayers:        return @"Layers & gradients";
        case IOModMessages:      return @"Direct messages";
        case IOModKeyboard:      return @"Dark keyboard";
        case IOModSearchOutline: return @"Search bar outlines";
        case IOModCardOutline:   return @"Card outlines";
        case IOModGlassEffects:  return @"Glass effects";
        case IOModGlassSwitches: return @"Instagram glass switches";
        case IOModKeychainFix:   return @"Keychain fix";
        case IOModSideloadFix:   return @"Sideload fix";
        case IOModAccent:        return @"Classic blue accent";
        case IOModFeedFilter:    return @"Feed filter";
        case IOModAdInsertion:   return @"Ad insertion off";
        case IOModCopyText:      return @"Copy any text";
        default:                 return @"";
    }
}

NSString *IOModDetail(IOMod mod) {
    switch (mod) {
        case IOModForcedDark:    return @"Every window stays in dark mode";
        case IOModViewRemap:     return @"Dark-gray view backgrounds become #000000";
        case IOModColorCreation: return @"#0C1014, #191C1F and Meta's teal are created black";
        case IOModPalette:       return @"DSPColor dark background values";
        case IOModListCells:     return @"IGDS list cells";
        case IOModLayers:        return @"Layer backgrounds and gradient stops";
        case IOModMessages:      return @"Threads black, received bubbles #262626";
        case IOModKeyboard:      return @"Dark keyboard in every text field";
        case IOModSearchOutline: return @"Thin outline so search bars stay visible on black";
        case IOModCardOutline:   return @"Thin outline around black cards and tips";
        case IOModGlassEffects:  return @"Glass effects become a regular blur";
        case IOModGlassSwitches:
            return [NSString stringWithFormat:@"%lu Liquid Glass options turned off", (unsigned long)sCount[mod]];
        case IOModAccent:        return @"#4A5DF6 indigo becomes #0095F6 blue";
        case IOModCopyText:      return @"Two-finger long press on a text";
        case IOModAdInsertion:
            return [NSString stringWithFormat:@"Stories, Reels swipes, feed, search · %u checks turned off",
                    IOAdInsertionPatched()];
        case IOModFeedFilter:
            return [NSString stringWithFormat:@"Removed: %u ads · %u suggestions · %u Threads · %u Facebook",
                    IOFeedFilterRemoved(0), IOFeedFilterRemoved(1), IOFeedFilterRemoved(2), IOFeedFilterRemoved(3)];
        case IOModSideloadFix:
            return [NSString stringWithFormat:@"App Store build · %u checks answered · %u app groups replaced",
                    IOSideloadFixHidden(), IOSideloadFixGroups()];
        case IOModKeychainFix: {
            NSString *team = IOKeychainFixTeam();
            if (!team) return @"Waiting for Instagram's first keychain access";
            unsigned n = IOKeychainFixRewrites();
            return n ? [NSString stringWithFormat:@"Team %@ · %u keychain requests redirected", team, n]
                     : [NSString stringWithFormat:@"Team %@ · nothing to redirect (original signature)", team];
        }
        default:                 return @"";
    }
}
