// InstaBlack — point d'entrée. Cible : com.burbn.instagram (testé sur aucune version : voir notes).
#import <UIKit/UIKit.h>
#import "OLEDManager.h"
#import "Preferences.h"

%group Core

// Mode sombre forcé : fenêtres créées dynamiquement incluses (alertes, menus, clavier).
%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    [[OLEDManager shared] applyForcedStyleToWindow:self];
}
- (void)becomeKeyWindow {
    %orig;
    [[OLEDManager shared] applyForcedStyleToWindow:self];
}
%end

// Recoloration conservatrice des fonds sombres des vues Instagram uniquement.
%hook UIView
- (void)setBackgroundColor:(UIColor *)color {
    UIColor *remapped = [[OLEDManager shared] remappedColorForColor:color view:self];
    %orig(remapped ?: color);
}
%end

%end // Core

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.burbn.instagram"]) return;
        %init(Core);
    }
}
