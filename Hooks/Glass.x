// Liquid Glass : essai du verre système d'iOS à la place du verre maison d'Instagram,
// via le réglage interne isSystemDefaultGlassEnabled (IGDSLauncherConfig, Instagram 457).
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../SafeMode.h"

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
