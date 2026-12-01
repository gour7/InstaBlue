// Instagram's design-system palette (Instagram 457, found with a runtime class dump).
// DSPColor stores a light and a dark ARGB value per color; the dark background value
// (#0C1014 family) and its "elevated" variant become pure black as soon as they are created.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../Core/OLEDManager.h"
#import "../Core/IOColor.h"
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

static inline BOOL IOARGBIsBackground(uint32_t argb) {
    if (((argb >> 24) & 0xFF) < 0xFA) return NO;   // opaque only
    CGFloat r = ((argb >> 16) & 0xFF) / 255.0, g = ((argb >> 8) & 0xFF) / 255.0, b = (argb & 0xFF) / 255.0;
    return IOIsDarkNeutral(r, g, b, IOBackgroundMaxBrightness);
}

#define IO_DARK(d)        (IOARGBIsBackground(d) ? 0xFF000000u : (d))
#define IO_DARK_ELEV(d,e) (IOARGBIsBackground(d) ? 0xFF000000u : (e))

%group DSP
%hook DSPColor
- (id)initWithLight:(uint32_t)l dark:(uint32_t)d {
    return %orig(l, IO_DARK(d));
}
- (id)initWithLight:(uint32_t)l dark:(uint32_t)d colorSpace:(NSInteger)cs {
    return %orig(l, IO_DARK(d), cs);
}
- (id)initWithLight:(uint32_t)l dark:(uint32_t)d lightElevated:(uint32_t)le {
    return %orig(l, IO_DARK(d), le);
}
- (id)initWithLight:(uint32_t)l dark:(uint32_t)d lightElevated:(uint32_t)le colorSpace:(NSInteger)cs {
    return %orig(l, IO_DARK(d), le, cs);
}
- (id)initWithLight:(uint32_t)l dark:(uint32_t)d darkElevated:(uint32_t)de {
    return %orig(l, IO_DARK(d), IO_DARK_ELEV(d, de));
}
- (id)initWithLight:(uint32_t)l dark:(uint32_t)d darkElevated:(uint32_t)de colorSpace:(NSInteger)cs {
    return %orig(l, IO_DARK(d), IO_DARK_ELEV(d, de), cs);
}
- (id)initWithLight:(uint32_t)l dark:(uint32_t)d lightElevated:(uint32_t)le darkElevated:(uint32_t)de {
    return %orig(l, IO_DARK(d), le, IO_DARK_ELEV(d, de));
}
- (id)initWithLight:(uint32_t)l dark:(uint32_t)d lightElevated:(uint32_t)le darkElevated:(uint32_t)de colorSpace:(NSInteger)cs {
    return %orig(l, IO_DARK(d), le, IO_DARK_ELEV(d, de), cs);
}
%end
%end

// IGDS list cells (Settings screen) override setBackgroundColor:, so the UIView hook misses them.
@interface IGDSListCellView : UIView
@end
%group ListCell
%hook IGDSListCellView
- (void)setBackgroundColor:(UIColor *)color {
    UIColor *remapped = [[OLEDManager shared] remappedColorForColor:color view:self];
    %orig(remapped ?: color);
}
%end
%end

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        if (IOSafeModeLevel() != IOSafeLevelNormal) return;
        if (!IOPrefGet(IOPrefTheme)) return;
        if (objc_getClass("DSPColor")) {
            %init(DSP);
            IOModMark(IOModPalette);
        }
        if (objc_getClass("IGDSListCellView")) {
            %init(ListCell);
            IOModMark(IOModListCells);
        }
    }
}
