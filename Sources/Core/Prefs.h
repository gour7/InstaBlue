#import <Foundation/Foundation.h>

// User preferences, stored in Instagram's sandbox (suite com.instablue.prefs).
typedef NS_ENUM(NSInteger, IOPref) {
    IOPrefTheme = 0,        // pure black theme                 (restart to apply)
    IOPrefNoGlass,          // Liquid Glass off                  (restart to apply)
    IOPrefGlassSwitches,    // also turn off Instagram's own glass switches (restart)
    IOPrefKeychainFix,      // stay logged in after re-signing   (restart to apply)
    IOPrefKeepAwake,        // screen never auto-locks           (live)
    IOPrefFastAnimations,   // UI animations 1.5x faster         (live)
    IOPrefNoHaptics,        // Instagram's haptics off           (live)
    IOPrefHideMetaAI,       // Meta AI buttons and bars hidden   (new screens)
    IOPrefCount
};

BOOL IOPrefGet(IOPref pref);
void IOPrefSet(IOPref pref, BOOL value);
BOOL IOPrefNeedsRestart(IOPref pref);
void IOPrefResetToDefaults(void);   // black theme + Liquid Glass off on, extras off
void IOPrefTurnEverythingOff(void); // every feature off (recovery)
NSString *IOPrefTitle(IOPref pref);
NSString *IOPrefDetail(IOPref pref);

// Posted on the main thread when a preference changes (object: @(pref)).
extern NSString *const IOPrefDidChangeNotification;
