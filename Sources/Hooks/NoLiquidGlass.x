// Liquid Glass off — part of InstaBlue. Turns off Liquid Glass in Instagram.
//
// Three layers, from the broadest to the most specific:
//  1. System: opts the app into the pre-Liquid Glass design (UIDesignRequiresCompatibility),
//     honoured by the iOS versions that still support that key.
//  2. Effects: any UIGlassEffect handed to a UIVisualEffectView becomes a regular material blur;
//     glass container effects are dropped.
//  3. Instagram: its own Liquid Glass switches (isLiquidGlass…Enabled, usesLiquidGlass, …) are
//     found at runtime and forced off, so new Instagram builds are covered without a rebuild.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <mach-o/dyld.h>
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

static NSString *const kCompatKey = @"UIDesignRequiresCompatibility";

#pragma mark - 1. System design compatibility

%group Compat
%hook NSBundle
- (id)objectForInfoDictionaryKey:(NSString *)key {
    if (self == NSBundle.mainBundle && [key isEqualToString:kCompatKey]) return @YES;
    return %orig;
}
%end
%end

// UIKit reads the key through CFBundle as well, so the main bundle's (mutable) info dictionary
// is patched too. Guarded: if it is not mutable, only the NSBundle hook applies.
static void IOPatchInfoDictionary(void) {
    @try {
        id info = NSBundle.mainBundle.infoDictionary;
        if ([info isKindOfClass:[NSMutableDictionary class]] ||
            [NSStringFromClass([info class]) containsString:@"Mutable"] ||
            [NSStringFromClass([info class]) isEqualToString:@"__NSCFDictionary"]) {
            [(NSMutableDictionary *)info setObject:@YES forKey:kCompatKey];
        }
    } @catch (__unused NSException *e) {
    }
}

#pragma mark - 2. Glass effects

static Class sGlassEffect, sGlassContainerEffect;

static UIVisualEffect *IOReplaceGlass(UIVisualEffect *effect) {
    if (!effect) return effect;
    if (sGlassContainerEffect && [effect isKindOfClass:sGlassContainerEffect]) return nil;
    if (sGlassEffect && [effect isKindOfClass:sGlassEffect])
        return [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial];
    return effect;
}

%group Effects
%hook UIVisualEffectView
- (instancetype)initWithEffect:(UIVisualEffect *)effect {
    return %orig(IOReplaceGlass(effect));
}
- (void)setEffect:(UIVisualEffect *)effect {
    %orig(IOReplaceGlass(effect));
}
%end
%end

#pragma mark - 3. Instagram's own switches

// Selector decides the forced value: "…Disable…" / "…Killswitch…" -> YES, anything else -> NO.
static BOOL IOIsGlassSwitch(const char *sel, BOOL *value) {
    if (!strcasestr(sel, "liquidglass") && !strcasestr(sel, "systemdefaultglass")) return NO;
    *value = strcasestr(sel, "disable") || strcasestr(sel, "killswitch");
    return YES;
}

static NSUInteger IOPatchClass(Class cls) {
    NSUInteger patched = 0;
    unsigned int n = 0;
    Method *methods = class_copyMethodList(cls, &n);
    for (unsigned int i = 0; i < n; i++) {
        Method m = methods[i];
        const char *sel = sel_getName(method_getName(m));
        if (method_getNumberOfArguments(m) != 2) continue;   // getters / actions only (self, _cmd)
        char ret[8] = {0};
        method_getReturnType(m, ret, sizeof(ret));

        BOOL value = NO;
        if ((ret[0] == 'B' || ret[0] == 'c') && IOIsGlassSwitch(sel, &value)) {
            BOOL v = value;
            method_setImplementation(m, imp_implementationWithBlock(^BOOL(__unused id s) { return v; }));
            patched++;
        } else if (ret[0] == 'v' && strcasecmp(sel, "enableLiquidGlass") == 0) {
            method_setImplementation(m, imp_implementationWithBlock(^(__unused id s) {}));
            patched++;
        }
    }
    free(methods);
    return patched;
}

// Only Instagram's own images, and only classes whose name hints at switches or glass.
static NSUInteger IOPatchInstagramSwitches(void) {
    static const char *hints[] = {"Glass", "Config", "Experiment", "Gating", "Launcher", "Helper", NULL};
    const char *appPath = NSBundle.mainBundle.bundlePath.fileSystemRepresentation;
    size_t appLen = strlen(appPath);
    NSUInteger patched = 0;

    unsigned int imageCount = 0;
    const char **images = objc_copyImageNames(&imageCount);
    for (unsigned int i = 0; i < imageCount; i++) {
        if (strncmp(images[i], appPath, appLen) != 0) continue;
        unsigned int classCount = 0;
        const char **names = objc_copyClassNamesForImage(images[i], &classCount);
        for (unsigned int j = 0; j < classCount; j++) {
            BOOL hinted = NO;
            for (int h = 0; hints[h] && !hinted; h++) hinted = strstr(names[j], hints[h]) != NULL;
            if (!hinted) continue;
            Class cls = objc_getClass(names[j]);
            if (!cls) continue;
            patched += IOPatchClass(cls);                     // instance methods
            patched += IOPatchClass(object_getClass(cls));    // class methods
        }
        free(names);
    }
    free(images);
    NSLog(@"[InstaBlue] %lu Liquid Glass switches turned off", (unsigned long)patched);
    return patched;
}

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        IOSafeLevel safe = IOSafeModeLevel();
        if (safe == IOSafeLevelDisabled) return;
        if (!IOPrefGet(IOPrefNoGlass)) return;

        sGlassEffect          = objc_getClass("UIGlassEffect");
        sGlassContainerEffect = objc_getClass("UIGlassContainerEffect");

        IOPatchInfoDictionary();
        %init(Compat);
        IOModMark(IOModClassicDesign);
        if (sGlassEffect || sGlassContainerEffect) {
            %init(Effects);
            IOModMark(IOModGlassEffects);
        }
        if (safe == IOSafeLevelNormal) {   // the riskier part
            IOModSetCount(IOModGlassSwitches, IOPatchInstagramSwitches());
            IOModMark(IOModGlassSwitches);
        }
    }
}
