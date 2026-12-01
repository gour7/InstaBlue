// InstaBlue — entry point: pure black theme hooks (when enabled) and the always-on view hook.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "Core/OLEDManager.h"
#import "Core/SafeMode.h"
#import "Core/Mods.h"
#import "Core/Prefs.h"
#import "Core/Extras.h"

static BOOL sThemeOn = NO;

// Always installed: views appearing on screen (outlines for the theme, Meta AI hiding).
%hook UIView
- (void)didMoveToWindow {
    %orig;
    if (!self.window) return;
    if (sThemeOn) [[OLEDManager shared] outlineIfNeeded:self];
    IOHideMetaAIIfNeeded(self);
}
%end

%group Theme
// Forced dark mode, including windows created later (alerts, menus).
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

// Dark-gray view backgrounds (#121212, #1C1C1E…) -> pure black.
%hook UIView
- (void)setBackgroundColor:(UIColor *)color {
    UIColor *remapped = [[OLEDManager shared] remappedColorForColor:color view:self];
    %orig(remapped ?: color);
}
%end

// Dark keyboard.
%hook UITextField
- (UIKeyboardAppearance)keyboardAppearance { return UIKeyboardAppearanceDark; }
%end
%hook UITextView
- (UIKeyboardAppearance)keyboardAppearance { return UIKeyboardAppearanceDark; }
%end
%hook UISearchBar
- (UIKeyboardAppearance)keyboardAppearance { return UIKeyboardAppearanceDark; }
%end
%end // Theme

%group Layers
// Backgrounds set directly on a layer, bypassing the view.
%hook CALayer
- (void)setBackgroundColor:(CGColorRef)color {
    CGColorRef remapped = [[OLEDManager shared] remappedBackgroundForLayer:self color:color];
    %orig(remapped ?: color);
}
%end

// Dark-gray gradients (top of screens, transitions).
%hook CAGradientLayer
- (void)setColors:(NSArray *)colors {
    NSArray *remapped = [[OLEDManager shared] remappedGradientColors:colors layer:self];
    %orig(remapped ?: colors);
}
%end
%end // Layers

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        IOSafeLevel safe = IOSafeModeLevel();
        if (safe == IOSafeLevelDisabled) return;
        %init;   // always-on view hook

        if (!IOPrefGet(IOPrefTheme)) return;
        sThemeOn = YES;
        [OLEDManager shared];
        %init(Theme);
        IOModMark(IOModForcedDark);
        IOModMark(IOModViewRemap);
        IOModMark(IOModKeyboard);
        IOModMark(IOModSearchOutline);
        IOModMark(IOModCardOutline);
        if (safe == IOSafeLevelNormal) {
            %init(Layers);
            IOModMark(IOModLayers);
        }
    }
}
