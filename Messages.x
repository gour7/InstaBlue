// Messages.x — thème OLED des conversations (DM).
// Classes issues des noms présents dans le binaire Instagram 457.0.0 ; chaque groupe n'est
// initialisé que si la classe existe réellement (NSClassFromString), pour éviter tout crash
// si Instagram les renomme.
#import <UIKit/UIKit.h>
#import "../OLEDManager.h"
#import "../Preferences.h"

// Écran de conversation : repasse les fonds (liste de messages, conteneur) par le filtre OLED.
%group DMThreadContainer
%hook IGDirectThreadContainerView
- (void)didMoveToWindow {
    %orig;
    if (self.window) [[OLEDManager shared] refreshBackgroundsInTree:self depth:3];
}
%end
%end

// Bulles : la hiérarchie n'est connue qu'une fois la bulle insérée, on repasse ses fonds alors.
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
        if (NSClassFromString(@"IGDirectThreadContainerView"))     %init(DMThreadContainer);
        if (NSClassFromString(@"IGDirectMessageBubbleContainerView")) %init(DMBubbleContainer);
    }
}
