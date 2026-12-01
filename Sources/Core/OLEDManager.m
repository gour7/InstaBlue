#import "OLEDManager.h"
#import "IOColor.h"
#import <os/lock.h>
#import <objc/runtime.h>

// Received DM bubbles: #262626, above the black threshold (0.13) so they stay distinguishable.
static const CGFloat kBubbleGray = 0.15;
static const CGFloat kEpsilon    = 0.004;

// Per-class cache, keyed by Class pointer.
enum { kChecked = 1 << 0, kRemappable = 1 << 1, kBubble = 1 << 2, kSearch = 1 << 3 };

static CFMutableDictionaryRef sClassFlags;   // Class -> flags (uintptr_t)
static os_unfair_lock sLock = OS_UNFAIR_LOCK_INIT;
static UIColor *sBlack, *sBubble;
static CGColorRef sBlackCG;
static UITraitCollection *sDark;
static NSString *sAppPath;

// Reentrancy guard: setters triggered from inside our own code are passed through untouched.
static __thread BOOL sInside = NO;

@implementation OLEDManager

+ (instancetype)shared {
    static OLEDManager *m;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sClassFlags = CFDictionaryCreateMutable(NULL, 0, NULL, NULL);
        sBlack   = [UIColor colorWithWhite:0.0 alpha:1.0];
        // Built from a CGColor so the color-creation hook never touches it.
        CGColorSpaceRef srgb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
        CGFloat comps[4] = {kBubbleGray, kBubbleGray, kBubbleGray, 1.0};
        CGColorRef bubble = CGColorCreate(srgb, comps);
        sBubble  = [UIColor colorWithCGColor:bubble];
        CGColorRelease(bubble);
        CGColorSpaceRelease(srgb);
        sBlackCG = CGColorRetain(sBlack.CGColor);
        sDark    = [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark];
        sAppPath = NSBundle.mainBundle.bundlePath;
        m = [OLEDManager new];
    });
    return m;
}

#pragma mark - Class filter

// Search bars of every family (IGSearchBar…, IGNavSearchBar, CDSSearchBar, BCNSearchBar, PRMSearchBar,
// UISearchTextField…), but not their managers, cells, buttons or blur layers.
static BOOL IOIsSearchBarClass(Class cls, NSString *name) {
    static Class searchTextField;
    static NSArray<NSString *> *include, *exclude;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        searchTextField = NSClassFromString(@"UISearchTextField");
        include = @[@"SearchBar", @"SearchField", @"SearchInput", @"SearchTextField"];
        exclude = @[@"Manager", @"Presenter", @"Helper", @"Factory", @"Spec", @"Placeholder", @"Button",
                    @"Cell", @"Blur", @"Accessory", @"Filter", @"Count", @"Utils", @"Params", @"Container"];
    });
    if (searchTextField && [cls isSubclassOfClass:searchTextField]) return YES;
    BOOL match = NO;
    for (NSString *k in include) if ([name containsString:k]) { match = YES; break; }
    if (!match) return NO;
    for (NSString *k in exclude) if ([name containsString:k]) return NO;
    return [cls isSubclassOfClass:[UIView class]];
}

static uintptr_t IOComputeFlags(Class cls) {
    uintptr_t f = kChecked;
    NSString *name = NSStringFromClass(cls);

    if ([name hasPrefix:@"IGDirect"] && [name containsString:@"Bubble"] && ![name containsString:@"Mask"])
        f |= kBubble;
    if (IOIsSearchBarClass(cls, name)) f |= kSearch;

    // Only Instagram's own views (app binary + embedded frameworks) and public UIKit containers.
    BOOL inApp = [[NSBundle bundleForClass:cls].bundlePath hasPrefix:sAppPath];
    BOOL publicUIKit = [name hasPrefix:@"UI"];
    if (!(inApp || publicUIKit)) return f;
    if ([cls isSubclassOfClass:[UIVisualEffectView class]] ||
        [cls isSubclassOfClass:[UIImageView class]]) return f;

    static NSArray<NSString *> *excluded;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        excluded = @[@"Glass", @"Blur", @"Video", @"Camera", @"Keyboard", @"UIKB",
                     @"InputView", @"InputSet", @"StatusBar", @"RemoteKey", @"TextEffects"];
    });
    for (NSString *k in excluded)
        if ([name rangeOfString:k options:NSCaseInsensitiveSearch].location != NSNotFound) return f;

    return f | kRemappable;
}

static inline uintptr_t IOFlags(Class cls) {
    os_unfair_lock_lock(&sLock);
    uintptr_t f = (uintptr_t)CFDictionaryGetValue(sClassFlags, (__bridge const void *)cls);
    os_unfair_lock_unlock(&sLock);
    if (f) return f;
    f = IOComputeFlags(cls);   // computed outside the lock (may run ObjC code)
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

#pragma mark - Views

- (UIColor *)remappedColorForColor:(UIColor *)color view:(UIView *)view {
    // Fast path: nothing to do, or a color we produced ourselves.
    if (sInside || !color || !view || color == sBlack || color == sBubble) return nil;
    if (!(IOFlags(object_getClass(view)) & kRemappable)) return nil;

    sInside = YES;
    UIColor *result = nil;
    @try {
        CGFloat r, g, b, a;
        UIColor *dark = [color resolvedColorWithTraitCollection:sDark];
        if (IOColorGetRGBA(dark, &r, &g, &b, &a) && a >= IOMinOpaqueAlpha &&
            IOIsDarkNeutral(r, g, b, IOViewMaxBrightness)) {
            BOOL bubble = IOIsInDirectBubble(view);
            CGFloat target = bubble ? kBubbleGray : 0.0;
            BOOL already = fabs(MAX(r, MAX(g, b)) - target) < kEpsilon;
            if (!already) result = bubble ? sBubble : sBlack;
        }
    } @catch (__unused NSException *e) {
        result = nil;
    }
    sInside = NO;
    return result;
}

- (void)refreshBackgroundsInTree:(UIView *)root depth:(NSInteger)depth {
    if (!root || depth < 0 || root.hidden) return;
    UIColor *c = root.backgroundColor;
    if (c && c != sBlack && c != sBubble) root.backgroundColor = c;   // goes through the hook again
    for (UIView *s in root.subviews) [self refreshBackgroundsInTree:s depth:depth - 1];
}

#pragma mark - Layers

// The view that owns a layer: its delegate, or the delegate of a parent layer.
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
    if (sInside || !color || color == sBlackCG) return NULL;

    // Cheap, allocation-free color test first: almost every call stops here.
    CGFloat r, g, b, a;
    if (!IOCGColorGetRGBA(color, &r, &g, &b, &a) || a < IOMinOpaqueAlpha ||
        !IOIsDarkNeutral(r, g, b, IOBackgroundMaxBrightness)) return NULL;

    sInside = YES;
    CGColorRef result = NULL;
    @try {
        UIView *owner = IOOwnerView(layer);
        if (owner && (IOFlags(object_getClass(owner)) & kRemappable) &&
            !IOInControl(owner) && !IOIsInDirectBubble(owner))
            result = sBlackCG;
    } @catch (__unused NSException *e) {
        result = NULL;
    }
    sInside = NO;
    return result;
}

- (NSArray *)remappedGradientColors:(NSArray *)colors layer:(CALayer *)layer {
    if (sInside || colors.count == 0) return nil;

    // Find dark-gray stops first (no allocation), only then look at the owner view.
    NSMutableIndexSet *hits = nil;
    for (NSUInteger i = 0; i < colors.count; i++) {
        CGFloat r, g, b, a;
        if (IOCGColorGetRGBA((__bridge CGColorRef)colors[i], &r, &g, &b, &a) &&
            IOIsDarkNeutral(r, g, b, IOViewMaxBrightness)) {
            if (!hits) hits = [NSMutableIndexSet indexSet];
            [hits addIndex:i];
        }
    }
    if (!hits) return nil;

    sInside = YES;
    NSMutableArray *out = nil;
    @try {
        UIView *owner = IOOwnerView(layer);
        if (owner && (IOFlags(object_getClass(owner)) & kRemappable)) {
            out = [colors mutableCopy];
            [hits enumerateIndexesUsingBlock:^(NSUInteger i, BOOL *stop) {
                CGFloat alpha = CGColorGetAlpha((__bridge CGColorRef)colors[i]);
                out[i] = (__bridge id)[UIColor colorWithWhite:0.0 alpha:alpha].CGColor;
            }];
        }
    } @catch (__unused NSException *e) {
        out = nil;
    }
    sInside = NO;
    return out;
}

#pragma mark - Search bar outline

static const void *kOutlinedKey = &kOutlinedKey;

// The rounded "field" of a search bar: the bar itself or a descendant (3 levels) with a corner
// radius, at least half the bar's width and a field-like height. Largest one wins.
static UIView *IOSearchField(UIView *bar) {
    UIView *best = nil;
    CGFloat bestArea = 0, minWidth = CGRectGetWidth(bar.bounds) * 0.5;
    NSMutableArray<UIView *> *level = [NSMutableArray arrayWithObject:bar];
    for (int depth = 0; depth <= 3 && level.count; depth++) {
        NSMutableArray<UIView *> *next = [NSMutableArray array];
        for (UIView *v in level) {
            CGSize s = v.bounds.size;
            if (v.layer.cornerRadius >= 6 && s.width >= minWidth && s.height >= 24 && s.height <= 64 &&
                s.width * s.height > bestArea) {
                best = v; bestArea = s.width * s.height;
            }
            [next addObjectsFromArray:v.subviews];
        }
        level = next;
    }
    return best;
}

static CGColorRef IOOutlineColor(void) {
    static CGColorRef outline;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ outline = CGColorRetain([UIColor colorWithWhite:1.0 alpha:0.18].CGColor); });
    return outline;
}

static void IOApplyOutline(UIView *v) {
    if (objc_getAssociatedObject(v, kOutlinedKey) || v.layer.borderWidth > 0) return;   // keep existing borders
    v.layer.borderWidth = 1.0;
    v.layer.borderColor = IOOutlineColor();
    objc_setAssociatedObject(v, kOutlinedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL IOIsBlackSurface(UIColor *color) {
    if (!color) return NO;
    CGFloat r, g, b, a;
    UIColor *dark = [color resolvedColorWithTraitCollection:sDark];
    return IOColorGetRGBA(dark, &r, &g, &b, &a) && a >= IOMinOpaqueAlpha && MAX(r, MAX(g, b)) <= 0.01;
}

// A card: rounded, black, smaller than the window, tall enough to be a surface, not a control,
// not media (no image covering most of it).
static BOOL IOIsBlackCard(UIView *v, UIWindow *window) {
    CGSize s = v.bounds.size;
    if (v.layer.cornerRadius < 8 || s.height < 44 || s.width < 80) return NO;
    if (s.width >= CGRectGetWidth(window.bounds) - 4) return NO;
    if ([v isKindOfClass:[UIControl class]] || [v isKindOfClass:[UIImageView class]]) return NO;
    if (!IOIsBlackSurface(v.backgroundColor)) return NO;
    for (UIView *sub in v.subviews) {
        if ([sub isKindOfClass:[UIImageView class]] && !sub.hidden &&
            sub.bounds.size.width * sub.bounds.size.height >= 0.6 * s.width * s.height) return NO;
    }
    return YES;
}

- (void)outlineIfNeeded:(UIView *)view {
    if (!view.window) return;
    uintptr_t flags = IOFlags(object_getClass(view));
    BOOL search = flags & kSearch;
    BOOL maybeCard = (flags & kRemappable) && view.layer.cornerRadius >= 8;
    if (!search && !maybeCard) return;

    // Wait one run-loop turn so the view has been laid out and styled.
    __weak UIView *weakView = view;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *v = weakView;
        UIWindow *window = v.window;
        if (!window) return;
        if (search) {
            UIView *field = IOSearchField(v);
            if (!field && [v isKindOfClass:NSClassFromString(@"UISearchTextField")]) {
                field = v;   // system search field: rounded by an image, give its layer the same radius
                if (field.layer.cornerRadius < 6) field.layer.cornerRadius = 10;
            }
            if (field) IOApplyOutline(field);
        } else if (IOIsBlackCard(v, window)) {
            IOApplyOutline(v);
        }
    });
}

#pragma mark - Forced dark mode

- (void)applyDarkToWindow:(UIWindow *)window {
    if (window && window.overrideUserInterfaceStyle != UIUserInterfaceStyleDark)
        window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
}
@end
