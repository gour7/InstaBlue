// Liquid Glass: ask Instagram to use the system glass instead of its own, through its internal
// isSystemDefaultGlassEnabled switch (IGDSLauncherConfig, Instagram 457). Experimental.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../Core/SafeMode.h"

%group SystemGlass
%hook IGDSLauncherConfig
- (BOOL)isSystemDefaultGlassEnabled { return YES; }
%end
%end

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        if (IOSafeModeLevel() != IOSafeLevelNormal) return;
        Class c = objc_getClass("IGDSLauncherConfig");
        if (c && class_getInstanceMethod(c, @selector(isSystemDefaultGlassEnabled))) %init(SystemGlass);
    }
}
