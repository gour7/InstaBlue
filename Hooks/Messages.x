#import <UIKit/UIKit.h>
#import "../OLEDManager.h"
#import "../Preferences.h"

// Classes privées d'Instagram : on les déclare comme UIView pour que le compilateur
// connaisse leurs propriétés (window, subviews…). Elles ne sont hookées que si elles existent.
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
        if (!IBPreferences.oledEnabled || !IBPreferences.dmTheme) return;
        if (NSClassFromString(@"IGDirectThreadContainerView"))        %init(DMThreadContainer);
        if (NSClassFromString(@"IGDirectMessageBubbleContainerView")) %init(DMBubbleContainer);
    }
}
