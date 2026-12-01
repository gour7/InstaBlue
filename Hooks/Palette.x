// Palette d'Instagram (Instagram 457, d'après InstaOledDump) : on remplace le fond sombre
// à la source, au lieu de deviner vue par vue.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../OLEDManager.h"

// Fond sombre principal d'Instagram (#0C1014) et voisins : opaque, neutre, très sombre.
static const CGFloat kPaletteMaxBrightness = 0.10;
static const CGFloat kWrapMaxBrightness    = 0.20;
static const CGFloat kMaxChroma            = 0.06;

static BOOL IOARGBIsBackground(uint32_t argb) {
    CGFloat a = ((argb >> 24) & 0xFF) / 255.0;
    CGFloat r = ((argb >> 16) & 0xFF) / 255.0, g = ((argb >> 8) & 0xFF) / 255.0, b = (argb & 0xFF) / 255.0;
    CGFloat mx = MAX(r, MAX(g, b)), mn = MIN(r, MIN(g, b));
    return a > 0.98 && mx <= kPaletteMaxBrightness && (mx - mn) <= kMaxChroma;
}

static BOOL IOColorIsDarkBackground(UIColor *c, CGFloat maxBrightness) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![c getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat w = 0;
        if (![c getWhite:&w alpha:&a]) return NO;
        r = g = b = w;
    }
    CGFloat mx = MAX(r, MAX(g, b)), mn = MIN(r, MIN(g, b));
    return a > 0.98 && mx <= maxBrightness && (mx - mn) <= kMaxChroma && mx > 0.003;
}

// Couleur de fond renvoyée par un thème : noir en mode sombre, inchangée sinon.
static UIColor *IOOledify(UIColor *c) {
    if (!c) return c;
    static UITraitCollection *dark;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ dark = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark]; });
    if (!IOColorIsDarkBackground([c resolvedColorWithTraitCollection:dark], kWrapMaxBrightness)) return c;
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return tc.userInterfaceStyle == UIUserInterfaceStyleDark ? UIColor.blackColor
                                                                  : [c resolvedColorWithTraitCollection:tc];
    }];
}

#pragma mark - DSPColor (palette du design system)

// Si la valeur sombre est le fond principal, la variante sombre « élevée » (feuilles, menus)
// est aussi passée en noir.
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
- (UIColor *)colorWithIsDarkMode:(BOOL)isDark {
    UIColor *c = %orig;
    return (isDark && IOColorIsDarkBackground(c, kPaletteMaxBrightness)) ? UIColor.blackColor : c;
}
%end
%end

#pragma mark - Fonds de thème

%group IGColorProviderHooks
%hook IGColorProvider
- (UIColor *)primaryBackground { return IOOledify(%orig); }
%end
%end

%group ForceDarkHooks
%hook IGColorForceDarkModeAlias
+ (UIColor *)primaryBackgroundWithForceDarkMode:(BOOL)force {
    UIColor *c = %orig;
    return (force && IOColorIsDarkBackground(c, kWrapMaxBrightness)) ? UIColor.blackColor : IOOledify(c);
}
%end
%end

%group HMDSHooks
%hook HMDSColor
+ (UIColor *)primaryBackground { return IOOledify(%orig); }
%end
%end

%group CDSHooks
%hook CDSTheme
- (UIColor *)containerBackgroundColor { return IOOledify(%orig); }
%end
%end

%group SheetHooks
%hook FOACommonSheetThemeConfig
- (UIColor *)backgroundColor { return IOOledify(%orig); }
%end
%end

// Cellules de liste IGDS (écran « Paramètres et activité ») : setBackgroundColor: surchargé.
@interface IGDSListCellView : UIView
@end
%group ListCellHooks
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
        if (objc_getClass("DSPColor"))                  %init(DSP);
        if (objc_getClass("IGColorProvider"))           %init(IGColorProviderHooks);
        Class forceDark = objc_getClass("IGColorSwift.IGColorForceDarkMode");
        if (forceDark)                                  %init(ForceDarkHooks, IGColorForceDarkModeAlias = forceDark);
        if (objc_getClass("HMDSColor"))                 %init(HMDSHooks);
        if (objc_getClass("CDSTheme"))                  %init(CDSHooks);
        if (objc_getClass("FOACommonSheetThemeConfig")) %init(SheetHooks);
        if (objc_getClass("IGDSListCellView"))          %init(ListCellHooks);
    }
}
