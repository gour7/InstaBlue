#import "SafeMode.h"

#ifndef IO_VERSION
#define IO_VERSION "dev"
#endif

#ifndef IO_SAFEMODE_SUITE
#define IO_SAFEMODE_SUITE "com.instaoled.safemode"
#endif

// Each tweak passes its own suite, so InstaOled and InstaOledNoGlass keep separate counters.
static NSString *const kSuite     = @IO_SAFEMODE_SUITE;
static NSString *const kVersion   = @"version";
static NSString *const kCrashes   = @"earlyCrashes";
static NSString *const kLaunching = @"launching";
static const NSTimeInterval kStableAfter = 15.0;   // seconds without a crash = successful launch

IOSafeLevel IOSafeModeLevel(void) {
    static IOSafeLevel level;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSUserDefaults *d = [[NSUserDefaults alloc] initWithSuiteName:kSuite];
        NSString *version = @IO_VERSION;
        if (![[d stringForKey:kVersion] isEqualToString:version]) {   // new version: start over
            [d setObject:version forKey:kVersion];
            [d setInteger:0 forKey:kCrashes];
            [d setBool:NO forKey:kLaunching];
        }
        NSInteger crashes = [d integerForKey:kCrashes];
        if ([d boolForKey:kLaunching]) crashes++;   // the previous launch did not last 15 s
        [d setInteger:crashes forKey:kCrashes];
        [d setBool:YES forKey:kLaunching];
        [d synchronize];   // must hit disk before a potential early crash

        level = crashes >= 4 ? IOSafeLevelDisabled : crashes >= 2 ? IOSafeLevelNoRisky : IOSafeLevelNormal;
        if (level != IOSafeLevelNormal)
            NSLog(@"[%@] safe mode %ld (%ld failed launches)", kSuite, (long)level, (long)crashes);

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kStableAfter * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [d setBool:NO forKey:kLaunching];
            // A clean launch in normal mode resets the counter. In safe mode the counter is kept,
            // so a crashing hook is not re-enabled until the next version.
            if (level == IOSafeLevelNormal) [d setInteger:0 forKey:kCrashes];
            [d synchronize];
        });
    });
    return level;
}
