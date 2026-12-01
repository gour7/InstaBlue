#import <Foundation/Foundation.h>

// Safe mode: if Instagram crashes several launches in a row, risky hooks are switched off
// automatically. The counter resets with every new tweak version.
typedef NS_ENUM(NSInteger, IOSafeLevel) {
    IOSafeLevelNormal   = 0,   // everything on
    IOSafeLevelNoRisky  = 1,   // color-creation, palette, layer and glass-switch hooks off
    IOSafeLevelDisabled = 2,   // tweak fully off
};

IOSafeLevel IOSafeModeLevel(void);
