// Liquid Glass off — part of InstaBlue.
//
// Deliberately narrow, so it cannot interfere with anything else in Instagram:
//  1. Effects: a UIGlassEffect handed to a UIVisualEffectView becomes a regular material blur;
//     glass container effects are dropped. Only visual effects are touched.
//  2. Instagram switches (optional): BOOL getters about Liquid Glass are forced to NO, only on
//     - IGDSLauncherConfig, for the getters known from Instagram 457, and
//     - classes whose own name contains "LiquidGlass".
//     No other class is inspected, no getter is ever forced to YES, nothing else is modified.
//
// Earlier versions also patched Instagram's Info.plist in memory and scanned every "Config" /
// "Experiment" class; that touched app-wide state and could trip Instagram's own checks, so it
// is gone.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../Core/IOEnv.h"
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

#pragma mark - 1. Glass effects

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

#pragma mark - 2. Instagram's Liquid Glass switches

static IMP sReturnNO;

// Replaces one BOOL getter (no arguments) with "return NO". Returns YES if patched.
static BOOL IOForceNO(Class cls, SEL sel) {
    Method m = class_getInstanceMethod(cls, sel);
    if (!m || method_getNumberOfArguments(m) != 2) return NO;
    char ret[4] = {0};
    method_getReturnType(m, ret, sizeof(ret));
    if (ret[0] != 'B' && ret[0] != 'c') return NO;
    // Only patch a method the class itself implements, never an inherited one.
    unsigned int n = 0;
    Method *own = class_copyMethodList(cls, &n);
    BOOL isOwn = NO;
    for (unsigned int i = 0; i < n && !isOwn; i++) isOwn = own[i] == m;
    free(own);
    if (!isOwn) return NO;
    method_setImplementation(m, sReturnNO);
    return YES;
}

// A Liquid Glass getter: starts like a question and names Liquid Glass.
static BOOL IOIsGlassGetterName(const char *sel) {
    BOOL question = strncmp(sel, "is", 2) == 0 || strncmp(sel, "should", 6) == 0 ||
                    strncmp(sel, "uses", 4) == 0 || strncmp(sel, "enable", 6) == 0;
    BOOL negative = strcasestr(sel, "disable") || strcasestr(sel, "kill") || strcasestr(sel, "fallback");
    return question && !negative && (strcasestr(sel, "liquidglass") || strcasestr(sel, "systemdefaultglass"));
}

static NSUInteger IOPatchGetters(Class cls) {
    NSUInteger patched = 0;
    unsigned int n = 0;
    Method *methods = class_copyMethodList(cls, &n);
    SEL *candidates = calloc(n ? n : 1, sizeof(SEL));
    unsigned int count = 0;
    for (unsigned int i = 0; i < n; i++) {
        SEL sel = method_getName(methods[i]);
        if (IOIsGlassGetterName(sel_getName(sel))) candidates[count++] = sel;
    }
    free(methods);
    for (unsigned int i = 0; i < count; i++) patched += IOForceNO(cls, candidates[i]);
    free(candidates);
    return patched;
}

static NSUInteger IOPatchInstagramSwitches(void) {
    NSUInteger patched = 0;

    // Getters known from Instagram 457 (IGDSLauncherConfig).
    Class launcher = objc_getClass("IGDSLauncherConfig");
    if (launcher) {
        static const char *known[] = {
            "isSystemDefaultGlassEnabled", "isLiquidGlassInAppNotificationEnabled",
            "isLiquidGlassIconBarButtonEnabled", "isLiquidGlassNavigationContentStylePinningEnabled",
            "isLiquidGlassEaseInOutBlurEnabled", "isLiquidGlassCGContextBlurEnabled", NULL};
        for (int i = 0; known[i]; i++) patched += IOForceNO(launcher, sel_registerName(known[i]));
    }

    // Classes whose own name says Liquid Glass, in Instagram's binaries only.
    const char *appPath = NSBundle.mainBundle.bundlePath.fileSystemRepresentation;
    size_t appLen = strlen(appPath);
    unsigned int imageCount = 0;
    const char **images = objc_copyImageNames(&imageCount);
    for (unsigned int i = 0; i < imageCount; i++) {
        if (strncmp(images[i], appPath, appLen) != 0) continue;
        unsigned int classCount = 0;
        const char **names = objc_copyClassNamesForImage(images[i], &classCount);
        for (unsigned int j = 0; j < classCount; j++) {
            if (!strstr(names[j], "LiquidGlass")) continue;
            Class cls = objc_getClass(names[j]);
            if (!cls) continue;
            patched += IOPatchGetters(cls);
            patched += IOPatchGetters(object_getClass(cls));
        }
        free(names);
    }
    free(images);
    return patched;
}

%ctor {
    @autoreleasepool {
        if (!IOIsInstagramApp()) return;
        IOSafeLevel safe = IOSafeModeLevel();
        if (safe == IOSafeLevelDisabled || !IOPrefGet(IOPrefNoGlass)) return;

        sGlassEffect          = objc_getClass("UIGlassEffect");
        sGlassContainerEffect = objc_getClass("UIGlassContainerEffect");
        if (sGlassEffect || sGlassContainerEffect) {
            %init(Effects);
            IOModMark(IOModGlassEffects);
        }

        if (safe == IOSafeLevelNormal && IOPrefGet(IOPrefGlassSwitches)) {
            sReturnNO = imp_implementationWithBlock(^BOOL(__unused id s) { return NO; });
            IOModSetCount(IOModGlassSwitches, IOPatchInstagramSwitches());
            IOModMark(IOModGlassSwitches);
        }
    }
}
