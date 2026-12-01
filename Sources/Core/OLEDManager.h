#import <UIKit/UIKit.h>

// Decides which views and layers get recolored, and what they get recolored to.
@interface OLEDManager : NSObject
+ (instancetype)shared;

// Pure black (or the DM received-bubble gray) when `color` is a dark-gray background
// that should be recolored on `view`; nil otherwise. Idempotent.
- (UIColor *)remappedColorForColor:(UIColor *)color view:(UIView *)view;

// Same idea for a color set directly on a layer (stricter threshold). NULL = leave unchanged.
- (CGColorRef)remappedBackgroundForLayer:(CALayer *)layer color:(CGColorRef)color;

// Gradient colors with dark-gray stops turned black (alpha kept). nil = leave unchanged.
- (NSArray *)remappedGradientColors:(NSArray *)colors layer:(CALayer *)layer;

// Re-applies backgrounds of a view tree through the filter (for views built before our hooks ran).
- (void)refreshBackgroundsInTree:(UIView *)root depth:(NSInteger)depth;

// Rounded surfaces that end up black on black (search bars, cards, tips) get a thin outline so
// they stay visible.
- (void)outlineIfNeeded:(UIView *)view;

// Forces dark mode on a window.
- (void)applyDarkToWindow:(UIWindow *)window;
@end
