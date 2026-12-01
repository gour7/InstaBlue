#import "OLEDManager.h"
#import "Preferences.h"

// Seuils : un « fond sombre à recolorer » est opaque, quasi neutre, luminosité faible.
static const CGFloat kMaxBrightness = 0.20;   // ex. #121212, #1C1C1E, #262626
static const CGFloat kMaxChroma     = 0.06;   // exclut les couleurs vives / teintées
static const CGFloat kMinAlpha      = 0.98;   // exclut voiles et scrims translucides
static const CGFloat kBubbleGray    = 0.11;   // bulles de DM reçues : ~#1C1C1C (0 = noir, 1 = blanc)
static const CGFloat kEpsilon       = 0.004;

@implementation OLEDManager {
    NSMutableDictionary<NSString *, NSNumber *> *_classCache;   // classe -> recolorable ?
    NSMutableDictionary<NSString *, NSNumber *> *_bubbleCache;  // classe -> bulle de DM ?
    NSLock *_lock;
}

+ (instancetype)shared {
    static OLEDManager *m;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ m = [OLEDManager new]; });
    return m;
}

- (instancetype)init {
    if ((self = [super init])) {
        _classCache = [NSMutableDictionary new];
        _bubbleCache = [NSMutableDictionary new];
        _lock = [NSLock new];
    }
    return self;
}

#pragma mark - Filtrage des vues

// Vues recolorables : classes d'Instagram (app + frameworks embarqués) ET conteneurs UIKit publics.
// Exclus : privés UIKit, clavier, blurs, médias, Liquid Glass.
- (BOOL)isRemappableViewClass:(Class)cls {
    NSString *name = NSStringFromClass(cls);
    [_lock lock];
    NSNumber *cached = _classCache[name];
    [_lock unlock];
    if (cached) return cached.boolValue;

    BOOL ok = NO;
    NSBundle *b = [NSBundle bundleForClass:cls];
    BOOL inApp = [b.bundlePath hasPrefix:NSBundle.mainBundle.bundlePath];
    BOOL publicUIKit = [name hasPrefix:@"UI"] && ![name hasPrefix:@"_"];
    if ((inApp || publicUIKit) &&
        ![cls isSubclassOfClass:[UIVisualEffectView class]] &&
        ![cls isSubclassOfClass:[UIImageView class]] &&
        ![cls isSubclassOfClass:[UILabel class]]) {
        static NSArray<NSString *> *bad;
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            bad = @[@"Glass", @"Blur", @"Video", @"Camera", @"Keyboard", @"UIKB",
                    @"InputView", @"InputSet", @"StatusBar", @"RemoteKey", @"TextEffects"];
        });
        ok = YES;
        for (NSString *k in bad) {
            if ([name rangeOfString:k options:NSCaseInsensitiveSearch].location != NSNotFound) { ok = NO; break; }
        }
    }
    [_lock lock];
    _classCache[name] = @(ok);
    [_lock unlock];
    return ok;
}

// Bulle de message de DM : classe IGDirect…Bubble… (la vue elle-même ou l'un de ses 2 parents).
- (BOOL)isDirectBubbleClass:(Class)cls {
    NSString *name = NSStringFromClass(cls);
    [_lock lock];
    NSNumber *cached = _bubbleCache[name];
    [_lock unlock];
    if (cached) return cached.boolValue;
    BOOL yes = [name hasPrefix:@"IGDirect"] &&
               [name rangeOfString:@"Bubble"].location != NSNotFound &&
               [name rangeOfString:@"Mask"].location == NSNotFound;
    [_lock lock];
    _bubbleCache[name] = @(yes);
    [_lock unlock];
    return yes;
}

- (BOOL)isInDirectBubble:(UIView *)view {
    UIView *v = view;
    for (int i = 0; v && i < 3; i++, v = v.superview) {
        if ([self isDirectBubbleClass:[v class]]) return YES;
    }
    return NO;
}

#pragma mark - Calcul de la couleur

// Fond sombre quasi neutre, et pas déjà (à epsilon près) à la valeur cible.
static BOOL IBNeedsRemap(UIColor *c, CGFloat target) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![c getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat w = 0;
        if (![c getWhite:&w alpha:&a]) return NO;
        r = g = b = w;
    }
    CGFloat mx = MAX(r, MAX(g, b)), mn = MIN(r, MIN(g, b));
    if (a < kMinAlpha) return NO;
    if (mx > kMaxBrightness || (mx - mn) > kMaxChroma) return NO;
    if (fabs(mx - target) < kEpsilon && (mx - mn) < kEpsilon) return NO;   // idempotence
    return YES;
}

// Garde anti-boucle : un setBackgroundColor: déclenché depuis notre propre code est ignoré.
static __thread BOOL sInside = NO;

- (UIColor *)remappedColorForColor:(UIColor *)color view:(UIView *)view {
    if (sInside || !color || !view) return nil;
    if (!IBPreferences.oledEnabled) return nil;
    if (![self isRemappableViewClass:[view class]]) return nil;

    sInside = YES;
    UIColor *result = nil;
    @try {
        CGFloat target = (IBPreferences.dmTheme && [self isInDirectBubble:view]) ? kBubbleGray : 0.0;
        static UITraitCollection *dark;
        static dispatch_once_t once;
        dispatch_once(&once, ^{ dark = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark]; });
        UIColor *darkResolved = [color resolvedColorWithTraitCollection:dark];
        if (IBNeedsRemap(darkResolved, target)) {
            UIColor *darkTarget = [UIColor colorWithWhite:target alpha:1.0];
            // Cible en sombre, couleur d'origine en clair (si le mode sombre n'est pas forcé).
            result = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
                return (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
                    ? darkTarget
                    : [color resolvedColorWithTraitCollection:tc];
            }];
        }
    } @catch (__unused NSException *e) {
        result = nil;
    }
    sInside = NO;
    return result;
}

- (void)refreshBackgroundsInTree:(UIView *)root depth:(NSInteger)depth {
    if (!root || depth < 0) return;
    UIColor *c = root.backgroundColor;
    if (c) root.backgroundColor = c;   // repasse par le hook setBackgroundColor:
    for (UIView *s in root.subviews) [self refreshBackgroundsInTree:s depth:depth - 1];
}

#pragma mark - Mode sombre forcé

- (void)applyForcedStyleToWindow:(UIWindow *)window {
    if (!window) return;
    UIUserInterfaceStyle target = IBPreferences.forceDark ? UIUserInterfaceStyleDark
                                                          : UIUserInterfaceStyleUnspecified;
    if (window.overrideUserInterfaceStyle != target)
        window.overrideUserInterfaceStyle = target;
}
@end
