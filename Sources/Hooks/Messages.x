// Direct messages: thread and bubble containers are often built before their colors are final,
// so their backgrounds are re-run through the filter once they are on screen.
#import <UIKit/UIKit.h>
#import "../Core/OLEDManager.h"
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

// Private Instagram classes, declared as UIView so the compiler knows their properties.
@interface IGDirectThreadContainerView : UIView
@end
@interface IGDirectMessageBubbleContainerView : UIView
@end

%group DMThreadContainer
%hook IGDirectThreadContainerView
- (void)didMoveToWindow {
    %orig;
    if (self.window) [[OLEDManager shared] refreshBackgroundsInTree:self depth:3];
}
%end
%end

%group DMBubbleContainer
%hook IGDirectMessageBubbleContainerView
- (void)didMoveToWindow {
    %orig;
    if (self.window) [[OLEDManager shared] refreshBackgroundsInTree:self depth:3];
}
%end
%end

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        if (IOSafeModeLevel() == IOSafeLevelDisabled) return;
        if (!IOPrefGet(IOPrefTheme)) return;
        BOOL any = NO;
        if (NSClassFromString(@"IGDirectThreadContainerView"))        { %init(DMThreadContainer); any = YES; }
        if (NSClassFromString(@"IGDirectMessageBubbleContainerView")) { %init(DMBubbleContainer); any = YES; }
        if (any) IOModMark(IOModMessages);
    }
}
