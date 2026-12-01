// InstaOled — thème OLED (noir pur) pour Instagram, toujours actif, sans réglages.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "OLEDManager.h"
#import "SafeMode.h"

// Mode sombre forcé : y compris les fenêtres créées plus tard (alertes, menus).
%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    [[OLEDManager shared] applyDarkToWindow:self];
}
- (void)becomeKeyWindow {
    %orig;
    [[OLEDManager shared] applyDarkToWindow:self];
}
%end

// Fonds sombres (#121212, #1C1C1E…) -> noir pur.
%hook UIView
- (void)setBackgroundColor:(UIColor *)color {
    UIColor *remapped = [[OLEDManager shared] remappedColorForColor:color view:self];
    %orig(remapped ?: color);
}
%end

%group Layers
// Fonds posés directement sur le calque, sans passer par la vue.
%hook CALayer
- (void)setBackgroundColor:(CGColorRef)color {
    CGColorRef remapped = [[OLEDManager shared] remappedBackgroundForLayer:self color:color];
    %orig(remapped ?: color);
}
%end

// Dégradés gris foncés (haut de l'écran, transitions).
%hook CAGradientLayer
- (void)setColors:(NSArray *)colors {
    NSArray *remapped = [[OLEDManager shared] remappedGradientColors:colors layer:self];
    %orig(remapped ?: colors);
}
%end
%end // Layers

// Clavier sombre.
%hook UITextField
- (UIKeyboardAppearance)keyboardAppearance { return UIKeyboardAppearanceDark; }
%end
%hook UITextView
- (UIKeyboardAppearance)keyboardAppearance { return UIKeyboardAppearanceDark; }
%end
%hook UISearchBar
- (UIKeyboardAppearance)keyboardAppearance { return UIKeyboardAppearanceDark; }
%end

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        IOSafeLevel safe = IOSafeModeLevel();
        if (safe == IOSafeLevelDisabled) return;
        [OLEDManager shared];
        %init;
        if (safe == IOSafeLevelNormal) %init(Layers);
    }
}
