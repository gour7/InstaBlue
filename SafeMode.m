#import "SafeMode.h"

#ifndef IO_VERSION
#define IO_VERSION "dev"
#endif

static NSString *const kSuite    = @"com.instaoled.safemode";
static NSString *const kVersion  = @"version";
static NSString *const kCrashes  = @"earlyCrashes";
static NSString *const kLaunching = @"launching";
static const NSTimeInterval kStableAfter = 15.0;   // secondes sans crash = démarrage réussi

IOSafeLevel IOSafeModeLevel(void) {
    static IOSafeLevel level;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSUserDefaults *d = [[NSUserDefaults alloc] initWithSuiteName:kSuite];
        NSString *version = @IO_VERSION;
        if (![[d stringForKey:kVersion] isEqualToString:version]) {   // nouvelle version : on repart de zéro
            [d setObject:version forKey:kVersion];
            [d setInteger:0 forKey:kCrashes];
            [d setBool:NO forKey:kLaunching];
        }
        NSInteger crashes = [d integerForKey:kCrashes];
        if ([d boolForKey:kLaunching]) crashes++;   // le lancement précédent n'a pas tenu 15 s
        [d setInteger:crashes forKey:kCrashes];
        [d setBool:YES forKey:kLaunching];
        [d synchronize];

        level = crashes >= 4 ? IOSafeLevelDisabled : crashes >= 2 ? IOSafeLevelNoRisky : IOSafeLevelNormal;
        if (level != IOSafeLevelNormal)
            NSLog(@"[InstaOled] mode sans échec %ld (%ld démarrages ratés)", (long)level, (long)crashes);

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kStableAfter * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [d setBool:NO forKey:kLaunching];
            // Démarrage réussi en mode normal : compteur remis à zéro. En mode sans échec,
            // on garde le compteur pour ne pas réactiver un hook qui plante (jusqu'à la prochaine version).
            if (level == IOSafeLevelNormal) [d setInteger:0 forKey:kCrashes];
            [d synchronize];
        });
    });
    return level;
}
