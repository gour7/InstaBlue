// Shared color math. Everything here is inline and allocation-free so it can run on hot paths
// (every UIColor creation, every CALayer background change).
#pragma once
#import <UIKit/UIKit.h>

// Instagram's dark background is #0C1014 (~0.08) and its elevated surfaces (sheets, sticker and
// photo pickers) are #191C1F (~0.12). Its buttons are #25292E (~0.18) and #2B3036 (~0.21) and must
// stay visible, so the threshold sits between the two groups.
static const CGFloat IOBackgroundMaxBrightness = 0.13;  // creation-time and layer remapping
static const CGFloat IOViewMaxBrightness       = 0.20;  // UIView backgrounds (class-filtered)
static const CGFloat IOMaxChroma               = 0.06;  // "neutral": max - min component
static const CGFloat IOMinOpaqueAlpha          = 0.98;

// YES if (r, g, b) is a near-neutral dark gray that is not already black.
static inline BOOL IOIsDarkNeutral(CGFloat r, CGFloat g, CGFloat b, CGFloat maxBrightness) {
    CGFloat mx = MAX(r, MAX(g, b)), mn = MIN(r, MIN(g, b));
    return mx > 0.003 && mx <= maxBrightness && (mx - mn) <= IOMaxChroma;
}

// Meta's design system (Accounts Center sheets) uses a dark blue-green gray instead of a neutral
// one: #152127 sheet, #172025 / #1E272C groups. Red is clearly lower than green and blue there,
// unlike Instagram's own grays (#25292E, #2B3036) which are almost neutral.
static inline BOOL IOIsMetaDarkTeal(CGFloat r, CGFloat g, CGFloat b) {
    CGFloat mx = MAX(r, MAX(g, b));
    return mx > 0.003 && mx <= 0.18 && (g - r) >= 0.03 && (b - r) >= 0.045 && (b - r) <= 0.10 && b >= g - 0.01;
}

// Every background that should become black at creation time.
static inline BOOL IOIsBackgroundGray(CGFloat r, CGFloat g, CGFloat b) {
    return IOIsDarkNeutral(r, g, b, IOBackgroundMaxBrightness) || IOIsMetaDarkTeal(r, g, b);
}

// Instagram's indigo accent (#4A5DF6 buttons, #708DF7 links) -> classic Instagram blue (#0095F6).
// Hue 222°–245°, saturated and bright enough to be an accent; brightness and relative saturation
// are kept, so links stay lighter than buttons. Returns NO when the color is not an accent.
static inline BOOL IOAccentToBlue(CGFloat *r, CGFloat *g, CGFloat *b) {
    CGFloat mx = MAX(*r, MAX(*g, *b)), mn = MIN(*r, MIN(*g, *b)), d = mx - mn;
    if (mx < 0.55 || d <= 0 || d / mx < 0.45 || *b != mx) return NO;   // blue must dominate
    CGFloat h = 60.0 * (4.0 + (*r - *g) / d);                            // hue when blue is max
    if (h < 222.0 || h > 245.0) return NO;
    CGFloat s = MIN(1.0, (d / mx) / 0.70), v = mx;                       // #4A5DF6 (s=0.70) -> s=1
    CGFloat H = 203.7 / 60.0, f = H - 3.0;                               // 203.7° lies in sector 3
    CGFloat p = v * (1 - s), q = v * (1 - s * f);
    *r = p; *g = q; *b = v;
    return YES;
}

// Reads RGBA from a CGColor without allocating. Handles RGB and monochrome color spaces
// (sRGB, extended sRGB, Display P3, gray); returns NO for anything else (patterns, CMYK...).
static inline BOOL IOCGColorGetRGBA(CGColorRef color, CGFloat *r, CGFloat *g, CGFloat *b, CGFloat *a) {
    if (!color) return NO;
    CGColorSpaceRef space = CGColorGetColorSpace(color);
    if (!space) return NO;
    const CGFloat *c = CGColorGetComponents(color);
    size_t n = CGColorGetNumberOfComponents(color);
    switch (CGColorSpaceGetModel(space)) {
        case kCGColorSpaceModelRGB:
            if (n < 4) return NO;
            *r = c[0]; *g = c[1]; *b = c[2]; *a = c[3];
            return YES;
        case kCGColorSpaceModelMonochrome:
            if (n < 2) return NO;
            *r = *g = *b = c[0]; *a = c[1];
            return YES;
        default:
            return NO;
    }
}

// Same for a (non-dynamic or already resolved) UIColor.
static inline BOOL IOColorGetRGBA(UIColor *color, CGFloat *r, CGFloat *g, CGFloat *b, CGFloat *a) {
    if ([color getRed:r green:g blue:b alpha:a]) return YES;
    CGFloat w = 0;
    if (![color getWhite:&w alpha:a]) return NO;
    *r = *g = *b = w;
    return YES;
}
