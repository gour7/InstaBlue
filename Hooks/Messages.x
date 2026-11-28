#import <UIKit/UIKit.h>
#import "../OLEDManager.h"
#import "../Preferences.h"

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
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.burbn.instagram"]) return;
        if (!IBPreferences.oledEnabled || !IBPreferences.dmTheme) return;
        if (NSClassFromString(@"IGDirectThreadContainerView"))        %init(DMThreadContainer);
        if (NSClassFromString(@"IGDirectMessageBubbleContainerView")) %init(DMBubbleContainer);
    }
}
