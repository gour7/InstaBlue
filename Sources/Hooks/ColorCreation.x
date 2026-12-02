// Recolor at creation time, for every color whatever path it takes to reach the screen:
//  - black theme: near-neutral very dark grays (Instagram's #0C1014 background, #191C1F sheets,
//    and the dark teal of Meta's Accounts Center) become pure black, alpha kept;
//  - classic blue accent: Instagram's indigo accent becomes the classic #0095F6 blue.
// Buttons (#25292E, #2B3036) and other colors are left alone.
#import <UIKit/UIKit.h>
#import "../Core/IOEnv.h"
#import <objc/runtime.h>
#import "../Core/IOColor.h"
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

static BOOL sBlack, sAccent;

// Adjusts (r, g, b) in place; returns YES when the color changed.
static inline BOOL IOAdjust(CGFloat *r, CGFloat *g, CGFloat *b) {
    if (sBlack && IOIsBackgroundGray(*r, *g, *b)) { *r = *g = *b = 0; return YES; }
    if (sAccent && IOAccentToBlue(r, g, b)) return YES;
    return NO;
}

%group ColorCreation
%hook UIColor
+ (UIColor *)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    CGFloat R = r, G = g, B = b;
    return IOAdjust(&R, &G, &B) ? %orig(R, G, B, a) : %orig;
}
+ (UIColor *)colorWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    CGFloat R = r, G = g, B = b;
    return IOAdjust(&R, &G, &B) ? %orig(R, G, B, a) : %orig;
}
+ (UIColor *)colorWithWhite:(CGFloat)w alpha:(CGFloat)a {
    return (sBlack && IOIsBackgroundGray(w, w, w)) ? %orig(0, a) : %orig;
}
- (UIColor *)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    CGFloat R = r, G = g, B = b;
    return IOAdjust(&R, &G, &B) ? %orig(R, G, B, a) : %orig;
}
- (UIColor *)initWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    CGFloat R = r, G = g, B = b;
    return IOAdjust(&R, &G, &B) ? %orig(R, G, B, a) : %orig;
}
- (UIColor *)initWithWhite:(CGFloat)w alpha:(CGFloat)a {
    return (sBlack && IOIsBackgroundGray(w, w, w)) ? %orig(0, a) : %orig;
}
%end
%end

// UIColor is a class cluster: [UIColor alloc] may return a private subclass that reimplements
// the initializers. Hook that class too when it does.
%group ColorCreationAlloc
%hook IOColorAllocClass
- (UIColor *)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    CGFloat R = r, G = g, B = b;
    return IOAdjust(&R, &G, &B) ? %orig(R, G, B, a) : %orig;
}
- (UIColor *)initWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    CGFloat R = r, G = g, B = b;
    return IOAdjust(&R, &G, &B) ? %orig(R, G, B, a) : %orig;
}
- (UIColor *)initWithWhite:(CGFloat)w alpha:(CGFloat)a {
    return (sBlack && IOIsBackgroundGray(w, w, w)) ? %orig(0, a) : %orig;
}
%end
%end

static BOOL IOClassImplements(Class cls, SEL sel) {
    unsigned int n = 0;
    Method *ms = class_copyMethodList(cls, &n);
    BOOL found = NO;
    for (unsigned int i = 0; i < n && !found; i++) found = method_getName(ms[i]) == sel;
    free(ms);
    return found;
}

%ctor {
    @autoreleasepool {
        if (!IOIsInstagramApp()) return;
        if (IOSafeModeLevel() != IOSafeLevelNormal) return;
        sBlack  = IOPrefGet(IOPrefTheme);
        sAccent = IOPrefGet(IOPrefAccentBlue);
        if (!sBlack && !sAccent) return;
        %init(ColorCreation);
        if (sBlack)  IOModMark(IOModColorCreation);
        if (sAccent) IOModMark(IOModAccent);
        id probe = [UIColor alloc];
        Class allocClass = object_getClass(probe);
        probe = [probe initWithWhite:1.0 alpha:1.0];   // always initialized before release
        (void)probe;
        if (allocClass && allocClass != [UIColor class] &&
            IOClassImplements(allocClass, @selector(initWithRed:green:blue:alpha:)))
            %init(ColorCreationAlloc, IOColorAllocClass = allocClass);
    }
}
