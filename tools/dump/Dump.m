// InstaOledDump — dylib de diagnostic (à ne pas garder installée).
//
// 1. Au lancement d'Instagram : liste les classes liées aux couleurs / au thème
//    (avec méthodes et propriétés) + la liste complète des classes d'Instagram,
//    puis ouvre le menu de partage avec le fichier .txt.
// 2. Appui long à 3 doigts : dump de l'écran affiché (arbre des vues + couleurs de fond),
//    pour repérer les zones qui restent grises.
//
// Les fichiers sont aussi enregistrés dans Documents/InstaOledDump/.

#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <dlfcn.h>

#pragma mark - Utilitaires

static NSString *IODDir(void) {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *dir = [docs stringByAppendingPathComponent:@"InstaOledDump"];
    [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

static NSString *IODStamp(void) {
    NSDateFormatter *f = [NSDateFormatter new];
    f.dateFormat = @"yyyyMMdd-HHmmss";
    return [f stringFromDate:[NSDate date]];
}

static NSString *IODAppVersion(void) {
    NSDictionary *i = NSBundle.mainBundle.infoDictionary;
    return [NSString stringWithFormat:@"%@ (%@)", i[@"CFBundleShortVersionString"], i[@"CFBundleVersion"]];
}

static UIViewController *IODTopController(void) {
    UIWindow *key = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (w.isKeyWindow) { key = w; break; }
            if (!key && !w.hidden) key = w;
        }
    }
    UIViewController *vc = key.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

static void IODShare(NSString *path) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *top = IODTopController();
        if (!top) return;
        UIActivityViewController *a =
            [[UIActivityViewController alloc] initWithActivityItems:@[[NSURL fileURLWithPath:path]]
                                              applicationActivities:nil];
        if (a.popoverPresentationController) {   // iPad
            a.popoverPresentationController.sourceView = top.view;
            a.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(top.view.bounds), CGRectGetMidY(top.view.bounds), 1, 1);
        }
        [top presentViewController:a animated:YES completion:nil];
    });
}

static NSString *IODWrite(NSString *name, NSString *text) {
    NSString *path = [IODDir() stringByAppendingPathComponent:
                      [NSString stringWithFormat:@"%@-%@.txt", name, IODStamp()]];
    [text writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
    return path;
}

#pragma mark - Dump des classes

static BOOL IODIsInteresting(NSString *name) {
    static NSArray<NSString *> *keys;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        keys = @[@"Color", @"Colour", @"Theme", @"Palette", @"Appearance", @"DarkMode",
                 @"Dark", @"Background", @"Semantic", @"Token", @"IGDS",
                 // Barre d'onglets, Liquid Glass et réglages internes (expériences / gating)
                 @"TabBar", @"Glass", @"Chrome", @"Experiment", @"Gating", @"LauncherConfig",
                 // Espace Comptes Meta (FOA / CDS / FDS)
                 @"FOA", @"CDS", @"FDS"];
    });
    for (NSString *k in keys)
        if ([name rangeOfString:k options:NSCaseInsensitiveSearch].location != NSNotFound) return YES;
    return NO;
}

static void IODAppendMethods(NSMutableString *out, Class cls, BOOL meta) {
    unsigned int n = 0;
    Method *ms = class_copyMethodList(meta ? object_getClass(cls) : cls, &n);
    for (unsigned int i = 0; i < n; i++) {
        const char *types = method_getTypeEncoding(ms[i]);
        [out appendFormat:@"  %c %s   [%s]\n", meta ? '+' : '-',
            sel_getName(method_getName(ms[i])), types ?: "?"];
    }
    free(ms);
}

static void IODAppendClass(NSMutableString *out, Class cls) {
    Class sup = class_getSuperclass(cls);
    [out appendFormat:@"\n@interface %s : %s\n", class_getName(cls), sup ? class_getName(sup) : "nil"];

    unsigned int np = 0;
    objc_property_t *ps = class_copyPropertyList(cls, &np);
    for (unsigned int i = 0; i < np; i++)
        [out appendFormat:@"  @property %s   [%s]\n", property_getName(ps[i]), property_getAttributes(ps[i]) ?: ""];
    free(ps);

    IODAppendMethods(out, cls, YES);
    IODAppendMethods(out, cls, NO);
    [out appendString:@"@end\n"];
}

static NSString *IODDumpClasses(void) {
    NSString *bundlePath = NSBundle.mainBundle.bundlePath;
    NSMutableString *out = [NSMutableString string];
    NSMutableArray<NSString *> *all = [NSMutableArray array];
    NSMutableArray<NSString *> *interesting = [NSMutableArray array];
    NSMutableString *images = [NSMutableString string];

    // Toutes les images (binaire principal + frameworks embarqués) de l'app.
    unsigned int ni = 0;
    const char **imgs = objc_copyImageNames(&ni);
    for (unsigned int i = 0; i < ni; i++) {
        NSString *img = @(imgs[i]);
        if (![img hasPrefix:bundlePath] && ![img containsString:@"/Instagram.app/"]) continue;
        unsigned int nc = 0;
        const char **names = objc_copyClassNamesForImage(imgs[i], &nc);
        [images appendFormat:@"  %@  (%u classes)\n", img.lastPathComponent, nc];
        for (unsigned int j = 0; j < nc; j++) {
            NSString *n = @(names[j]);
            [all addObject:n];
            if (IODIsInteresting(n)) [interesting addObject:n];
        }
        free(names);
    }
    free(imgs);

    [all sortUsingSelector:@selector(compare:)];
    [interesting sortUsingSelector:@selector(compare:)];

    [out appendFormat:@"InstaOledDump — classes\nInstagram %@ — iOS %@ — %@\n\n",
        IODAppVersion(), UIDevice.currentDevice.systemVersion, [NSDate date]];
    [out appendFormat:@"Images de l'app :\n%@\n", images];
    [out appendFormat:@"%lu classes au total, %lu liées aux couleurs/thème.\n",
        (unsigned long)all.count, (unsigned long)interesting.count];

    [out appendString:@"\n==================== CLASSES COULEURS / THÈME ====================\n"];
    for (NSString *n in interesting) {
        Class c = NSClassFromString(n);
        if (c) IODAppendClass(out, c);
    }

    [out appendString:@"\n==================== TOUTES LES CLASSES ====================\n"];
    for (NSString *n in all) [out appendFormat:@"%@\n", n];
    return out;
}

#pragma mark - Dump de l'écran

static NSString *IODHex(CGColorRef c) {
    if (!c) return @"-";
    UIColor *u = [UIColor colorWithCGColor:c];
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![u getRed:&r green:&g blue:&b alpha:&a]) {
        CGFloat w = 0;
        if (![u getWhite:&w alpha:&a]) return @"?";
        r = g = b = w;
    }
    return [NSString stringWithFormat:@"#%02X%02X%02X a=%.2f",
            (int)lround(r * 255), (int)lround(g * 255), (int)lround(b * 255), a];
}

static void IODAppendView(NSMutableString *out, UIView *v, int depth) {
    if (depth > 60) return;
    NSString *indent = [@"" stringByPaddingToLength:depth * 2 withString:@" " startingAtIndex:0];
    CGRect f = [v convertRect:v.bounds toView:nil];
    [out appendFormat:@"%@%s  frame=(%.0f,%.0f %.0fx%.0f)%@  bg=%@  layer.bg=%@\n",
        indent, class_getName(object_getClass(v)),
        f.origin.x, f.origin.y, f.size.width, f.size.height,
        v.hidden ? @" HIDDEN" : @"",
        IODHex(v.backgroundColor.CGColor), IODHex(v.layer.backgroundColor)];
    // Sous-calques sans vue (fonds dessinés directement sur un CALayer).
    for (CALayer *l in v.layer.sublayers) {
        if ([l.delegate isKindOfClass:[UIView class]] || !l.backgroundColor) continue;
        [out appendFormat:@"%@  · CALayer %s  bg=%@\n", indent, class_getName(object_getClass(l)), IODHex(l.backgroundColor)];
    }
    for (UIView *s in v.subviews) IODAppendView(out, s, depth + 1);
}

static void IODDumpScreen(void) {
    NSMutableString *out = [NSMutableString string];
    UIViewController *top = IODTopController();
    [out appendFormat:@"InstaOledDump — écran\nInstagram %@ — iOS %@\nContrôleur affiché : %s\n\n",
        IODAppVersion(), UIDevice.currentDevice.systemVersion, top ? class_getName(object_getClass(top)) : "?"];
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (w.hidden) continue;
            [out appendFormat:@"\n===== Fenêtre %s =====\n", class_getName(object_getClass(w))];
            IODAppendView(out, w, 0);
        }
    }
    IODShare(IODWrite(@"ecran", out));
}

#pragma mark - Geste et démarrage

@interface IODGesture : NSObject
@end
@implementation IODGesture
+ (instancetype)shared { static IODGesture *g; static dispatch_once_t o; dispatch_once(&o, ^{ g = [IODGesture new]; }); return g; }
- (void)fire:(UILongPressGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan) IODDumpScreen();
}
@end

static void IODInstallGesture(void) {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (objc_getAssociatedObject(w, @selector(fire:))) continue;
            UILongPressGestureRecognizer *g =
                [[UILongPressGestureRecognizer alloc] initWithTarget:[IODGesture shared] action:@selector(fire:)];
            g.numberOfTouchesRequired = 3;
            g.minimumPressDuration = 0.8;
            g.cancelsTouchesInView = NO;
            [w addGestureRecognizer:g];
            objc_setAssociatedObject(w, @selector(fire:), g, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
}

__attribute__((constructor)) static void IODInit(void) {
    if (![NSBundle.mainBundle.bundleIdentifier hasPrefix:@"com.burbn.instagram"]) return;
    __block id token = [NSNotificationCenter.defaultCenter
        addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue
                usingBlock:^(NSNotification *n) {
        IODInstallGesture();
        static dispatch_once_t once;
        dispatch_once(&once, ^{
            // Laisse Instagram finir de charger ses frameworks avant de lister les classes.
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 4 * NSEC_PER_SEC),
                           dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                NSString *path = IODWrite(@"classes", IODDumpClasses());
                IODShare(path);
            });
        });
    }];
    (void)token;
}
