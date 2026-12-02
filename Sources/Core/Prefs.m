#import "Prefs.h"

NSString *const IOPrefDidChangeNotification = @"IOPrefDidChangeNotification";

static NSString *IOPrefKey(IOPref pref) {
    switch (pref) {
        case IOPrefTheme:          return @"theme";
        case IOPrefNoGlass:        return @"noGlass";
        case IOPrefGlassSwitches:  return @"glassSwitches";
        case IOPrefAccentBlue:     return @"accentBlue";
        case IOPrefHideAds:        return @"hideAds";
        case IOPrefHideSuggestions:return @"hideSuggestions";
        case IOPrefHideThreads:    return @"hideThreads";
        case IOPrefHideFacebook:   return @"hideFacebook";
        case IOPrefCopyText:       return @"copyText";
        case IOPrefKeychainFix:    return @"keychainFix";
        case IOPrefSideloadFix:    return @"sideloadFix";
        case IOPrefKeepAwake:      return @"keepAwake";
        case IOPrefFastAnimations: return @"fastAnimations";
        case IOPrefNoHaptics:      return @"noHaptics";
        case IOPrefHideMetaAI:     return @"hideMetaAI";
        default:                   return nil;
    }
}

static NSUserDefaults *IODefaults(void) {
    static NSUserDefaults *d;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        d = [[NSUserDefaults alloc] initWithSuiteName:@"com.instablue.prefs"];
        [d registerDefaults:@{@"theme": @YES, @"noGlass": @YES, @"glassSwitches": @YES, @"accentBlue": @YES,
                              @"hideAds": @YES, @"hideSuggestions": @YES, @"hideThreads": @YES, @"hideFacebook": @YES,
                              @"copyText": @YES, @"keychainFix": @YES, @"sideloadFix": @YES, @"keepAwake": @NO,
                              @"fastAnimations": @NO, @"noHaptics": @NO, @"hideMetaAI": @NO}];
    });
    return d;
}

// Read once per launch for the hot paths, then kept in memory.
static BOOL sCache[IOPrefCount];
static dispatch_once_t sCacheOnce;

static void IOLoadCache(void) {
    dispatch_once(&sCacheOnce, ^{
        for (NSInteger i = 0; i < IOPrefCount; i++) sCache[i] = [IODefaults() boolForKey:IOPrefKey(i)];
    });
}

BOOL IOPrefGet(IOPref pref) {
    if (pref < 0 || pref >= IOPrefCount) return NO;
    IOLoadCache();
    return sCache[pref];
}

void IOPrefSet(IOPref pref, BOOL value) {
    if (pref < 0 || pref >= IOPrefCount) return;
    IOLoadCache();
    sCache[pref] = value;
    [IODefaults() setBool:value forKey:IOPrefKey(pref)];
    [[NSNotificationCenter defaultCenter] postNotificationName:IOPrefDidChangeNotification object:@(pref)];
}

BOOL IOPrefNeedsRestart(IOPref pref) {
    return pref == IOPrefTheme || pref == IOPrefNoGlass || pref == IOPrefGlassSwitches || pref == IOPrefKeychainFix || pref == IOPrefSideloadFix || pref == IOPrefAccentBlue;
    // Hide ads / suggestions: lists update live, story and Reels insertion after a restart.
}

void IOPrefResetToDefaults(void) {
    for (NSInteger i = 0; i < IOPrefCount; i++) [IODefaults() removeObjectForKey:IOPrefKey(i)];
    for (NSInteger i = 0; i < IOPrefCount; i++) IOPrefSet(i, [IODefaults() boolForKey:IOPrefKey(i)]);
}

void IOPrefTurnEverythingOff(void) {
    for (NSInteger i = 0; i < IOPrefCount; i++) IOPrefSet(i, NO);
}

NSString *IOPrefTitle(IOPref pref) {
    switch (pref) {
        case IOPrefTheme:          return @"Black theme";
        case IOPrefNoGlass:        return @"Liquid Glass off";
        case IOPrefGlassSwitches:  return @"Instagram glass switches";
        case IOPrefAccentBlue:     return @"Classic blue accent";
        case IOPrefHideAds:        return @"Hide ads";
        case IOPrefHideSuggestions:return @"Hide suggestions";
        case IOPrefHideThreads:    return @"Hide Threads";
        case IOPrefHideFacebook:   return @"Hide Facebook posts";
        case IOPrefCopyText:       return @"Copy any text";
        case IOPrefKeychainFix:    return @"Stay logged in";
        case IOPrefSideloadFix:    return @"Sideload fix";
        case IOPrefKeepAwake:      return @"Keep screen awake";
        case IOPrefFastAnimations: return @"Faster animations";
        case IOPrefNoHaptics:      return @"No haptics";
        case IOPrefHideMetaAI:     return @"Hide Meta AI";
        default:                   return @"";
    }
}

NSString *IOPrefDetail(IOPref pref) {
    switch (pref) {
        case IOPrefTheme:          return @"Pure black #000000 instead of Instagram's blue-gray";
        case IOPrefNoGlass:        return @"Glass effects become a regular blur";
        case IOPrefGlassSwitches:  return @"Also turns off Instagram's own Liquid Glass options";
        case IOPrefAccentBlue:     return @"Indigo buttons and links become Instagram's classic blue #0095F6";
        case IOPrefHideAds:        return @"Ads in the feed, stories, between Reels and in search";
        case IOPrefHideSuggestions:return @"Suggested accounts and suggestion units are removed";
        case IOPrefHideThreads:    return @"Threads posts and Threads promotions are removed";
        case IOPrefHideFacebook:   return @"Facebook and cross-posted units are removed";
        case IOPrefCopyText:       return @"Long-press with two fingers on a text to copy it";
        case IOPrefKeychainFix:    return @"Keychain fix for re-signed IPAs: no new login at each launch";
        case IOPrefSideloadFix:    return @"Re-signed IPA seen as App Store; missing app groups replaced";
        case IOPrefKeepAwake:      return @"The screen never auto-locks while Instagram is open";
        case IOPrefFastAnimations: return @"Transitions and animations play 1.5x faster";
        case IOPrefNoHaptics:      return @"Turns off Instagram's vibrations";
        case IOPrefHideMetaAI:     return @"Hides Meta AI buttons, shortcuts and bars";
        default:                   return @"";
    }
}
