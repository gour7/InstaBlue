// InstaBlack — point d'entrée. Cible : com.burbn.instagram.
#import <UIKit/UIKit.h>
#import "OLEDManager.h"
#import "Preferences.h"
#import "SettingsMenu.h"

%group Core

// Mode sombre forcé : fenêtres créées dynamiquement incluses (alertes, menus).
%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    [[OLEDManager shared] applyForcedStyleToWindow:self];
    [IBSettingsMenu installOnWindow:self];
}
- (void)becomeKeyWindow {
    %orig;
    [[OLEDManager shared] applyForcedStyleToWindow:self];
    [IBSettingsMenu installOnWindow:self];
}
%end

// Recoloration des fonds sombres (#121212, #1C1C1E…) en noir pur.
%hook UIView
- (void)setBackgroundColor:(UIColor *)color {
    UIColor *remapped = [[OLEDManager shared] remappedColorForColor:color view:self];
    %orig(remapped ?: color);
}
%end

%end // Core

// Clavier sombre.
%group Keyboard
%hook UITextField
- (UIKeyboardAppearance)keyboardAppearance { return UIKeyboardAppearanceDark; }
%end
%hook UITextView
- (UIKeyboardAppearance)keyboardAppearance { return UIKeyboardAppearanceDark; }
%end
%hook UISearchBar
- (UIKeyboardAppearance)keyboardAppearance { return UIKeyboardAppearanceDark; }
%end
%end // Keyboard

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        %init(Core);
        if (IBPreferences.keyboardOLED) %init(Keyboard);
    }
}
