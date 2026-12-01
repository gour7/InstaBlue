#import "SettingsMenu.h"
#import "Preferences.h"
#import "OLEDManager.h"
#import <objc/runtime.h>

static const void *kIBGestureKey = &kIBGestureKey;

@implementation IBSettingsMenu

+ (instancetype)shared {
    static IBSettingsMenu *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [IBSettingsMenu new]; });
    return s;
}

+ (void)installOnWindow:(UIWindow *)window {
    if (!window || objc_getAssociatedObject(window, kIBGestureKey)) return;
    UILongPressGestureRecognizer *g =
        [[UILongPressGestureRecognizer alloc] initWithTarget:[self shared] action:@selector(handle:)];
    g.numberOfTouchesRequired = 3;
    g.minimumPressDuration = 0.8;
    g.cancelsTouchesInView = NO;
    [window addGestureRecognizer:g];
    objc_setAssociatedObject(window, kIBGestureKey, g, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static UIViewController *IBTopController(UIViewController *vc) {
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

static NSString *IBRow(NSString *title, BOOL on) {
    return [NSString stringWithFormat:@"%@ %@", on ? @"✅" : @"⬜️", title];
}

- (void)handle:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    UIViewController *top = IBTopController(g.view.window.rootViewController);
    if (!top || [top isKindOfClass:[UIAlertController class]]) return;

    UIAlertController *a = [UIAlertController
        alertControllerWithTitle:@"InstaBlack"
                         message:@"Réglages OLED. Certains changements demandent de relancer Instagram."
                  preferredStyle:UIAlertControllerStyleActionSheet];

    __weak typeof(self) weakSelf = self;
    void (^add)(NSString *, BOOL, void (^)(void)) = ^(NSString *t, BOOL on, void (^toggle)(void)) {
        [a addAction:[UIAlertAction actionWithTitle:IBRow(t, on) style:UIAlertActionStyleDefault
                                            handler:^(UIAlertAction *_) { toggle(); [weakSelf applyAll]; }]];
    };
    add(@"Thème OLED (noir pur)", IBPreferences.oledEnabled, ^{ IBPreferences.oledEnabled = !IBPreferences.oledEnabled; });
    add(@"Forcer le mode sombre", IBPreferences.forceDark, ^{ IBPreferences.forceDark = !IBPreferences.forceDark; });
    add(@"OLED dans les DM", IBPreferences.dmTheme, ^{ IBPreferences.dmTheme = !IBPreferences.dmTheme; });
    add(@"Clavier sombre", IBPreferences.keyboardOLED, ^{ IBPreferences.keyboardOLED = !IBPreferences.keyboardOLED; });
    [a addAction:[UIAlertAction actionWithTitle:@"Réinitialiser" style:UIAlertActionStyleDestructive
                                        handler:^(UIAlertAction *_) { [IBPreferences resetToDefaults]; [weakSelf applyAll]; }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Fermer" style:UIAlertActionStyleCancel handler:nil]];

    UIPopoverPresentationController *pop = a.popoverPresentationController;
    if (pop) {   // iPad
        pop.sourceView = g.view;
        pop.sourceRect = CGRectMake(CGRectGetMidX(g.view.bounds), CGRectGetMidY(g.view.bounds), 1, 1);
    }
    [top presentViewController:a animated:YES completion:nil];
}

- (void)applyAll {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)scene).windows) {
            [[OLEDManager shared] applyForcedStyleToWindow:w];
            [[OLEDManager shared] refreshBackgroundsInTree:w depth:40];
        }
    }
}
@end
