// Four quick taps on the Home tab open the InstaBlue menu.
//
// Instagram's tab bar classes change between builds, so the Home tab is found structurally:
// the touched view sits inside a short "…TabBar…" view at the bottom of the window, and the
// touch lands in its first fifth (last fifth in right-to-left languages).
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../Core/SafeMode.h"
#import "../Menu/ModsMenu.h"

static const NSInteger      kTapsNeeded = 4;
static const NSTimeInterval kMaxGap     = 0.45;   // seconds between two taps
static const NSInteger      kTabCount   = 5;      // Home, Reels, Messages, Search, Profile

static NSInteger sTaps = 0;
static NSTimeInterval sLastTap = 0;

static BOOL IOIsHomeTabTouch(UITouch *touch, UIWindow *window) {
    UIView *v = touch.view;
    for (int depth = 0; v && depth < 10; depth++, v = v.superview) {
        const char *name = class_getName(object_getClass(v));
        if (!strstr(name, "TabBar") || strstr(name, "Button") || strstr(name, "Item")) continue;

        CGRect frame = [v convertRect:v.bounds toView:window];
        BOOL atBottom = CGRectGetHeight(frame) > 0 && CGRectGetHeight(frame) < 160 &&
                        CGRectGetMaxY(frame) > CGRectGetHeight(window.bounds) - 160;
        if (!atBottom) continue;

        CGFloat x = [touch locationInView:v].x, w = CGRectGetWidth(v.bounds);
        if (w <= 0) return NO;
        BOOL rtl = v.effectiveUserInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
        return rtl ? x > w * (1.0 - 1.0 / kTabCount) : x < w / kTabCount;
    }
    return NO;
}

%group Menu
%hook UIWindow
- (void)sendEvent:(UIEvent *)event {
    %orig;
    if (event.type != UIEventTypeTouches) return;
    for (UITouch *touch in event.allTouches) {
        if (touch.phase != UITouchPhaseEnded) continue;
        if (!IOIsHomeTabTouch(touch, self)) { sTaps = 0; continue; }

        NSTimeInterval now = touch.timestamp;
        sTaps = (now - sLastTap <= kMaxGap) ? sTaps + 1 : 1;
        sLastTap = now;
        if (sTaps >= kTapsNeeded) {
            sTaps = 0;
            UIWindow *window = self;
            dispatch_async(dispatch_get_main_queue(), ^{ [IOModsMenu presentFromWindow:window]; });
        }
    }
}
%end
%end

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        if (IOSafeModeLevel() == IOSafeLevelDisabled) return;
        %init(Menu);
    }
}
