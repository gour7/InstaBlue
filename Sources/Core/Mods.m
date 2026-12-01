#import "Mods.h"

static BOOL sActive[IOModCount];

void IOModMark(IOMod mod) {
    if (mod >= 0 && mod < IOModCount) sActive[mod] = YES;
}

BOOL IOModIsActive(IOMod mod) {
    return mod >= 0 && mod < IOModCount && sActive[mod];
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
        default:                 return @"";
    }
}
