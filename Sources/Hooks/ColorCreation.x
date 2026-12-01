// Recolor at creation time: any near-neutral, very dark gray (Instagram's #0C1014 background
// and its neighbours, plus the dark teal of Meta's Accounts Center) becomes pure black, alpha kept. This covers every screen, whatever path
// the color takes to reach the screen. Buttons (#25292E) and elevated surfaces are brighter
// than the threshold and are left alone.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../Core/IOColor.h"
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

#define IO_DARK(r, g, b) IOIsBackgroundGray((r), (g), (b))

%group ColorCreation
%hook UIColor
+ (UIColor *)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IO_DARK(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
+ (UIColor *)colorWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IO_DARK(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
+ (UIColor *)colorWithWhite:(CGFloat)w alpha:(CGFloat)a {
    return IO_DARK(w, w, w) ? %orig(0, a) : %orig;
}
- (UIColor *)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IO_DARK(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
- (UIColor *)initWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IO_DARK(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
- (UIColor *)initWithWhite:(CGFloat)w alpha:(CGFloat)a {
    return IO_DARK(w, w, w) ? %orig(0, a) : %orig;
}
%end
%end

// UIColor is a class cluster: [UIColor alloc] may return a private subclass that reimplements
// the initializers. Hook that class too when it does.
%group ColorCreationAlloc
%hook IOColorAllocClass
- (UIColor *)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IO_DARK(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
- (UIColor *)initWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IO_DARK(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
- (UIColor *)initWithWhite:(CGFloat)w alpha:(CGFloat)a {
    return IO_DARK(w, w, w) ? %orig(0, a) : %orig;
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
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        if (IOSafeModeLevel() != IOSafeLevelNormal) return;
        if (!IOPrefGet(IOPrefTheme)) return;
        %init(ColorCreation);
        IOModMark(IOModColorCreation);
        id probe = [UIColor alloc];
        Class allocClass = object_getClass(probe);
        probe = [probe initWithWhite:1.0 alpha:1.0];   // always initialized before release
        (void)probe;
        if (allocClass && allocClass != [UIColor class] &&
            IOClassImplements(allocClass, @selector(initWithRed:green:blue:alpha:)))
            %init(ColorCreationAlloc, IOColorAllocClass = allocClass);
    }
}
