#import "OLEDManager.h"
#import "Preferences.h"

// Seuils : un « fond sombre à recolorer » est opaque, quasi neutre, luminosité faible.
static const CGFloat kMaxBrightness = 0.20;   // ex. #121212, #1C1C1E, #262626
static const CGFloat kMaxChroma     = 0.06;   // exclut les couleurs vives / teintées
static const CGFloat kMinAlpha      = 0.98;   // exclut voiles et scrims translucides

@implementation OLEDManager {
    NSMutableDictionary<NSString *, NSNumber *> *_classCache; // classe -> recolorable ?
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
        _lock = [NSLock new];
    }
    return self;
}

#pragma mark - Filtrage des vues

// Vues recolorables : classes d'Instagram (app + frameworks embarqués) ET conteneurs UIKit publics
// (UIView, UIScrollView, UICollectionView, UITableView...), car la plupart des fonds d'écran
// sont posés sur ces classes standard. Exclus : privés UIKit, clavier, blurs, médias, Liquid Glass.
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

#pragma mark - Calcul de la couleur

static BOOL IBIsDarkNeutral(UIColor *c, CGFloat *outAlpha) {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![c getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat w = 0;
        if (![c getWhite:&w alpha:&a]) return NO;
        r = g = b = w;
    }
    CGFloat mx = MAX(r, MAX(g, b)), mn = MIN(r, MIN(g, b));
    if (outAlpha) *outAlpha = a;
    if (a < kMinAlpha) return NO;
    if (mx == 0) return NO;                 // déjà #000000 : rien à faire (idempotence)
    return (mx <= kMaxBrightness) && ((mx - mn) <= kMaxChroma);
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
        UITraitCollection *dark = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark];
        UIColor *darkResolved = [color resolvedColorWithTraitCollection:dark];
        if (IBIsDarkNeutral(darkResolved, NULL)) {
            // Noir en sombre, couleur d'origine en clair (si le mode sombre n'est pas forcé).
            result = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
                return (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
                    ? UIColor.blackColor
                    : [color resolvedColorWithTraitCollection:tc];
            }];
        }
    } @catch (__unused NSException *e) {
        result = nil;
    }
    sInside = NO;
    return result;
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
