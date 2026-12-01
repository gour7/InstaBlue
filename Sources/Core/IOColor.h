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
