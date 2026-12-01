#import <UIKit/UIKit.h>

// Runs `block` with haptics allowed even when "No haptics" is on (used by the menu).
void IOPlayHaptic(void (^block)(void));

// Hides `view` if it is a Meta AI entry point and "Hide Meta AI" is on.
void IOHideMetaAIIfNeeded(UIView *view);
