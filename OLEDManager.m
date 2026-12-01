#import "OLEDManager.h"
#import <os/lock.h>
#import <objc/runtime.h>

// Un « fond sombre à recolorer » est opaque, quasi neutre et de faible luminosité.
static const CGFloat kMaxBrightness = 0.20;   // ex. #121212, #1C1C1E, #262626
static const CGFloat kMaxLayerBrightness = 0.12;   // calques : plus strict, pour garder les boutons gris (#25292E)
static const CGFloat kMaxChroma     = 0.06;   // exclut les couleurs vives / teintées
static const CGFloat kMinAlpha      = 0.98;   // exclut voiles et scrims translucides
static const CGFloat kBubbleGray    = 0.11;   // bulles de DM reçues : ~#1C1C1C
static const CGFloat kEpsilon       = 0.004;

// Cache par classe (clé = pointeur de Class, pas de NSString) : bits de résultat.
enum { kChecked = 1 << 0, kRemappable = 1 << 1, kBubble = 1 << 2 };

static CFMutableDictionaryRef sClassFlags;   // Class -> flags (uintptr_t)
static os_unfair_lock sLock = OS_UNFAIR_LOCK_INIT;
static UIColor *sBlack, *sBubble;
static UITraitCollection *sDark;
static NSString *sAppPath;

@implementation OLEDManager

+ (instancetype)shared {
    static OLEDManager *m;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sClassFlags = CFDictionaryCreateMutable(NULL, 0, NULL, NULL);
        sBlack  = [UIColor colorWithWhite:0.0 alpha:1.0];
        sBubble = [UIColor colorWithWhite:kBubbleGray alpha:1.0];
        sDark   = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark];
        sAppPath = NSBundle.mainBundle.bundlePath;
        m = [OLEDManager new];
    });
    return m;
}

#pragma mark - Filtrage des classes

static uintptr_t IOComputeFlags(Class cls) {
    uintptr_t f = kChecked;
    NSString *name = NSStringFromClass(cls);

    if ([name hasPrefix:@"IGDirect"] && [name containsString:@"Bubble"] && ![name containsString:@"Mask"])
        f |= kBubble;

    // Vues d'Instagram (app + frameworks embarqués) et conteneurs UIKit publics uniquement.
    BOOL inApp = [[NSBundle bundleForClass:cls].bundlePath hasPrefix:sAppPath];
    BOOL publicUIKit = [name hasPrefix:@"UI"];
    if (!(inApp || publicUIKit)) return f;
    if ([cls isSubclassOfClass:[UIVisualEffectView class]] ||
        [cls isSubclassOfClass:[UIImageView class]]) return f;

    static NSArray<NSString *> *bad;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        bad = @[@"Glass", @"Blur", @"Video", @"Camera", @"Keyboard", @"UIKB",
                @"InputView", @"InputSet", @"StatusBar", @"RemoteKey", @"TextEffects"];
    });
    for (NSString *k in bad)
        if ([name rangeOfString:k options:NSCaseInsensitiveSearch].location != NSNotFound) return f;

    return f | kRemappable;
}

static inline uintptr_t IOFlags(Class cls) {
    os_unfair_lock_lock(&sLock);
    uintptr_t f = (uintptr_t)CFDictionaryGetValue(sClassFlags, (__bridge const void *)cls);
    os_unfair_lock_unlock(&sLock);
    if (f) return f;
    f = IOComputeFlags(cls);   // calculé hors verrou (peut appeler du code ObjC)
    os_unfair_lock_lock(&sLock);
    CFDictionarySetValue(sClassFlags, (__bridge const void *)cls, (const void *)f);
    os_unfair_lock_unlock(&sLock);
    return f;
}

static BOOL IOIsInDirectBubble(UIView *view) {
    UIView *v = view;
    for (int i = 0; v && i < 3; i++, v = v.superview)
        if (IOFlags(object_getClass(v)) & kBubble) return YES;
    return NO;
}

#pragma mark - Couleur

static BOOL IOComponents(UIColor *c, CGFloat *mx, CGFloat *mn, CGFloat *alpha) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![c getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat w = 0;
        if (![c getWhite:&w alpha:&a]) return NO;
        r = g = b = w;
    }
    *mx = MAX(r, MAX(g, b)); *mn = MIN(r, MIN(g, b)); *alpha = a;
    return YES;
}

static BOOL IOIsDarkNeutral(UIColor *c) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![c getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat w = 0;
        if (![c getWhite:&w alpha:&a]) return NO;
        r = g = b = w;
    }
    CGFloat mx = MAX(r, MAX(g, b)), mn = MIN(r, MIN(g, b));
    return a >= kMinAlpha && mx <= kMaxBrightness && (mx - mn) <= kMaxChroma;
}

static BOOL IOIsAlready(UIColor *c, CGFloat target) {
    CGFloat w = -1, a = 0;
    return [c getWhite:&w alpha:&a] && fabs(w - target) < kEpsilon && a >= kMinAlpha;
}

// Garde anti-réentrance (setBackgroundColor: appelé depuis notre propre code).
static __thread BOOL sInside = NO;

- (UIColor *)remappedColorForColor:(UIColor *)color view:(UIView *)view {
    // Chemin rapide : rien à faire, ou couleur déjà produite par nous.
    if (sInside || !color || !view || color == sBlack || color == sBubble) return nil;
    if (!(IOFlags(object_getClass(view)) & kRemappable)) return nil;

    sInside = YES;
    UIColor *result = nil;
    @try {
        UIColor *dark = [color resolvedColorWithTraitCollection:sDark];
        if (IOIsDarkNeutral(dark)) {
            BOOL bubble = IOIsInDirectBubble(view);
            CGFloat target = bubble ? kBubbleGray : 0.0;
            if (!IOIsAlready(dark, target)) result = bubble ? sBubble : sBlack;
        }
    } @catch (__unused NSException *e) {
        result = nil;
    }
    sInside = NO;
    return result;
}

#pragma mark - Calques (CALayer / CAGradientLayer)

// Vue « propriétaire » d'un calque : son délégué, ou celui d'un calque parent.
static UIView *IOOwnerView(CALayer *layer) {
    CALayer *l = layer;
    for (int i = 0; l && i < 4; i++, l = l.superlayer) {
        id d = l.delegate;
        if ([d isKindOfClass:[UIView class]]) return d;
    }
    return nil;
}

static BOOL IOInControl(UIView *v) {
    for (int i = 0; v && i < 3; i++, v = v.superview)
        if ([v isKindOfClass:[UIControl class]]) return YES;
    return NO;
}

- (CGColorRef)remappedBackgroundForLayer:(CALayer *)layer color:(CGColorRef)color {
    if (sInside || !color || CGColorEqualToColor(color, sBlack.CGColor)) return NULL;
    UIView *owner = IOOwnerView(layer);
    if (!owner || !(IOFlags(object_getClass(owner)) & kRemappable)) return NULL;

    sInside = YES;
    CGColorRef result = NULL;
    @try {
        CGFloat mx, mn, a;
        if (IOComponents([UIColor colorWithCGColor:color], &mx, &mn, &a) &&
            a >= kMinAlpha && mx <= kMaxLayerBrightness && (mx - mn) <= kMaxChroma &&
            !IOInControl(owner) && !IOIsInDirectBubble(owner))
            result = sBlack.CGColor;
    } @catch (__unused NSException *e) {
        result = NULL;
    }
    sInside = NO;
    return result;
}

// Dégradés (ex. haut de l'écran sous la barre de titre) : arrêts gris foncés -> noir, alpha conservé.
- (NSArray *)remappedGradientColors:(NSArray *)colors layer:(CALayer *)layer {
    if (sInside || colors.count == 0) return nil;
    UIView *owner = IOOwnerView(layer);
    if (!owner || !(IOFlags(object_getClass(owner)) & kRemappable)) return nil;

    sInside = YES;
    NSMutableArray *out = nil;
    @try {
        for (NSUInteger i = 0; i < colors.count; i++) {
            CGColorRef c = (__bridge CGColorRef)colors[i];
            CGFloat mx, mn, a;
            if (!IOComponents([UIColor colorWithCGColor:c], &mx, &mn, &a)) continue;
            if (mx > kMaxBrightness || (mx - mn) > kMaxChroma || mx < kEpsilon) continue;
            if (!out) out = [colors mutableCopy];
            out[i] = (__bridge id)[UIColor colorWithWhite:0.0 alpha:a].CGColor;
        }
    } @catch (__unused NSException *e) {
        out = nil;
    }
    sInside = NO;
    return out;
}

- (void)refreshBackgroundsInTree:(UIView *)root depth:(NSInteger)depth {
    if (!root || depth < 0 || root.hidden) return;
    UIColor *c = root.backgroundColor;
    if (c && c != sBlack && c != sBubble) root.backgroundColor = c;   // repasse par le hook
    for (UIView *s in root.subviews) [self refreshBackgroundsInTree:s depth:depth - 1];
}

#pragma mark - Mode sombre forcé

- (void)applyDarkToWindow:(UIWindow *)window {
    if (window && window.overrideUserInterfaceStyle != UIUserInterfaceStyleDark)
        window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
}
@end
