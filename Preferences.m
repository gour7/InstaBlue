#import "Preferences.h"

static NSString *const kSuite = @"com.instablack.prefs";

static NSUserDefaults *IBDefaults(void) {
    static NSUserDefaults *d;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        d = [[NSUserDefaults alloc] initWithSuiteName:kSuite];
        [d registerDefaults:@{@"oled": @YES, @"forceDark": @YES, @"dm": @YES,
                              @"keyboard": @YES, @"full": @NO}];
    });
    return d;
}

@implementation IBPreferences
+ (BOOL)oledEnabled { return [IBDefaults() boolForKey:@"oled"]; }
+ (void)setOledEnabled:(BOOL)v { [IBDefaults() setBool:v forKey:@"oled"]; }
+ (BOOL)forceDark { return [IBDefaults() boolForKey:@"forceDark"]; }
+ (void)setForceDark:(BOOL)v { [IBDefaults() setBool:v forKey:@"forceDark"]; }
+ (BOOL)dmTheme { return [IBDefaults() boolForKey:@"dm"]; }
+ (void)setDmTheme:(BOOL)v { [IBDefaults() setBool:v forKey:@"dm"]; }
+ (BOOL)keyboardOLED { return [IBDefaults() boolForKey:@"keyboard"]; }
+ (void)setKeyboardOLED:(BOOL)v { [IBDefaults() setBool:v forKey:@"keyboard"]; }
+ (BOOL)fullOLED { return [IBDefaults() boolForKey:@"full"]; }
+ (void)setFullOLED:(BOOL)v { [IBDefaults() setBool:v forKey:@"full"]; }
+ (void)resetToDefaults {
    for (NSString *k in @[@"oled", @"forceDark", @"dm", @"keyboard", @"full"])
        [IBDefaults() removeObjectForKey:k];
}
@end
