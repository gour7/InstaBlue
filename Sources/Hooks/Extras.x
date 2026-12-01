// Extra quality-of-life features, each behind a preference (toggled in the menu).
// They only rely on public UIKit behaviour, not on Instagram's private code.
#import <UIKit/UIKit.h>
#import "../Core/IOEnv.h"
#import <objc/runtime.h>
#import "../Core/Prefs.h"
#import "../Core/SafeMode.h"
#import "../Core/Extras.h"

#pragma mark - Keep screen awake

// Only ever forces the idle timer off; when the pref is off, Instagram keeps full control
// (it disables the timer itself during videos, for example).
static void IOApplyKeepAwake(void) {
    if (IOPrefGet(IOPrefKeepAwake)) UIApplication.sharedApplication.idleTimerDisabled = YES;
}

%hook UIApplication
// Instagram re-enables the idle timer when a video ends; keep it off while the pref is on.
- (void)setIdleTimerDisabled:(BOOL)disabled {
    %orig(IOPrefGet(IOPrefKeepAwake) ? YES : disabled);
}
%end

#pragma mark - Faster animations

static const float kFastSpeed = 1.5f;

// System keyboard windows keep their own timing.
static BOOL IOIsSystemWindow(UIWindow *w) {
    const char *name = class_getName(object_getClass(w));
    return strstr(name, "Keyboard") || strstr(name, "TextEffects") || strstr(name, "RemoteKey");
}

static void IOApplySpeedToWindow(UIWindow *w) {
    if (IOIsSystemWindow(w)) return;
    float speed = IOPrefGet(IOPrefFastAnimations) ? kFastSpeed : 1.0f;
    if (w.layer.speed != speed) w.layer.speed = speed;
}

static void IOApplySpeedEverywhere(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) IOApplySpeedToWindow(w);
    }
}

%hook UIWindow
- (void)becomeKeyWindow {
    %orig;
    IOApplySpeedToWindow(self);
}
- (void)makeKeyAndVisible {
    %orig;
    IOApplySpeedToWindow(self);
}
%end

#pragma mark - No haptics

static __thread BOOL sAllowHaptic = NO;

void IOPlayHaptic(void (^block)(void)) {
    sAllowHaptic = YES;
    block();
    sAllowHaptic = NO;
}

static inline BOOL IOHapticsMuted(void) { return IOPrefGet(IOPrefNoHaptics) && !sAllowHaptic; }

%hook UIImpactFeedbackGenerator
- (void)impactOccurred { if (!IOHapticsMuted()) %orig; }
- (void)impactOccurredWithIntensity:(CGFloat)intensity { if (!IOHapticsMuted()) %orig; }
%end
%hook UISelectionFeedbackGenerator
- (void)selectionChanged { if (!IOHapticsMuted()) %orig; }
%end
%hook UINotificationFeedbackGenerator
- (void)notificationOccurred:(UINotificationFeedbackType)type { if (!IOHapticsMuted()) %orig; }
%end

#pragma mark - Hide Meta AI

// Meta AI entry points only (buttons, shortcuts, bars, composer, donut), not whole screens.
static BOOL IOIsMetaAIEntryClass(Class cls) {
    static CFMutableDictionaryRef cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = CFDictionaryCreateMutable(NULL, 0, NULL, NULL); });
    const void *cached = CFDictionaryGetValue(cache, (__bridge const void *)cls);
    if (cached) return cached == (const void *)(uintptr_t)2;

    const char *name = class_getName(cls);
    BOOL match = NO;
    if (strstr(name, "MetaAI")) {
        static const char *parts[] = {"Button", "Shortcut", "Bar", "Composer", "Donut", "EntryPoint", "Pill", "Chip", NULL};
        for (int i = 0; parts[i] && !match; i++) match = strstr(name, parts[i]) != NULL;
    }
    CFDictionarySetValue(cache, (__bridge const void *)cls, (const void *)(uintptr_t)(match ? 2 : 1));
    return match;
}

void IOHideMetaAIIfNeeded(UIView *view) {
    if (IOPrefGet(IOPrefHideMetaAI) && IOIsMetaAIEntryClass(object_getClass(view))) view.hidden = YES;
}

%hook UIView
- (void)setHidden:(BOOL)hidden {
    // Instagram may un-hide its Meta AI buttons; keep them hidden while the pref is on.
    if (!hidden && IOPrefGet(IOPrefHideMetaAI) && IOIsMetaAIEntryClass(object_getClass(self))) hidden = YES;
    %orig(hidden);
}
%end

#pragma mark - Startup

%ctor {
    @autoreleasepool {
        if (!IOIsInstagramApp()) return;
        if (IOSafeModeLevel() == IOSafeLevelDisabled) return;
        %init;
        NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
        [nc addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue
                    usingBlock:^(NSNotification *n) { IOApplyKeepAwake(); IOApplySpeedEverywhere(); }];
        [nc addObserverForName:IOPrefDidChangeNotification object:nil queue:NSOperationQueue.mainQueue
                    usingBlock:^(NSNotification *n) {
            IOPref pref = [n.object integerValue];
            if (pref == IOPrefKeepAwake) {
                if (IOPrefGet(IOPrefKeepAwake)) IOApplyKeepAwake();
                else UIApplication.sharedApplication.idleTimerDisabled = NO;   // hand control back once
            }
            if (pref == IOPrefFastAnimations) IOApplySpeedEverywhere();
        }];
    }
}
