// Remplacement à la création des couleurs : tout gris neutre très sombre (le fond #0C1014
// d'Instagram et ses voisins) devient noir pur, transparence conservée. Couvre tous les écrans,
// quel que soit le chemin par lequel la couleur arrive à l'écran.
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "../SafeMode.h"

static const CGFloat kMaxBrightness = 0.10;   // #0C1014 ≈ 0.08 ; boutons #25292E ≈ 0.18 non touchés
static const CGFloat kMaxChroma     = 0.06;

static inline BOOL IOIsDarkGray(CGFloat r, CGFloat g, CGFloat b) {
    CGFloat mx = MAX(r, MAX(g, b)), mn = MIN(r, MIN(g, b));
    return mx > 0.003 && mx <= kMaxBrightness && (mx - mn) <= kMaxChroma;
}

%group ColorCreation
%hook UIColor
+ (UIColor *)colorWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IOIsDarkGray(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
+ (UIColor *)colorWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IOIsDarkGray(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
+ (UIColor *)colorWithWhite:(CGFloat)w alpha:(CGFloat)a {
    return IOIsDarkGray(w, w, w) ? %orig(0, a) : %orig;
}
- (UIColor *)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IOIsDarkGray(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
- (UIColor *)initWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IOIsDarkGray(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
- (UIColor *)initWithWhite:(CGFloat)w alpha:(CGFloat)a {
    return IOIsDarkGray(w, w, w) ? %orig(0, a) : %orig;
}
%end
%end

// UIColor est un « class cluster » : [UIColor alloc] peut renvoyer une sous-classe privée qui
// réimplémente les init. On hooke aussi cette classe si elle est différente.
%group ColorCreationAlloc
%hook IOColorAllocClass
- (UIColor *)initWithRed:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IOIsDarkGray(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
- (UIColor *)initWithDisplayP3Red:(CGFloat)r green:(CGFloat)g blue:(CGFloat)b alpha:(CGFloat)a {
    return IOIsDarkGray(r, g, b) ? %orig(0, 0, 0, a) : %orig;
}
- (UIColor *)initWithWhite:(CGFloat)w alpha:(CGFloat)a {
    return IOIsDarkGray(w, w, w) ? %orig(0, a) : %orig;
}
%end
%end

static BOOL IOClassImplements(Class cls, SEL sel) {
    unsigned int n = 0;
    Method *ms = class_copyMethodList(cls, &n);
    BOOL found = NO;
    for (unsigned int i = 0; i < n && !found; i++) found = method_getName(ms[i]) == sel;
    free(ms);
    return found;
}

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
        if (IOSafeModeLevel() != IOSafeLevelNormal) return;
        %init(ColorCreation);
        id probe = [UIColor alloc];
        Class allocClass = object_getClass(probe);
        probe = [probe initWithWhite:1.0 alpha:1.0];   // objet toujours initialisé avant libération
        (void)probe;
        if (allocClass && allocClass != [UIColor class] &&
            IOClassImplements(allocClass, @selector(initWithRed:green:blue:alpha:)))
            %init(ColorCreationAlloc, IOColorAllocClass = allocClass);
    }
}
