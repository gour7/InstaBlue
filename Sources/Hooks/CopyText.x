// Copy any text: a two-finger long press on a text copies it and shows a small confirmation.
// Works with UIKit labels and text views, and with Instagram's own text views through their
// accessibility label (which carries the visible text).
#import <UIKit/UIKit.h>
#import "../Core/IOEnv.h"
#import <objc/runtime.h>
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

static NSString *IOTextOfView(UIView *v) {
    for (int depth = 0; v && depth < 4; depth++, v = v.superview) {
        NSString *text = nil;
        if ([v isKindOfClass:[UILabel class]]) text = ((UILabel *)v).text;
        else if ([v isKindOfClass:[UITextView class]]) text = ((UITextView *)v).text;
        else if ([v isKindOfClass:[UITextField class]]) text = ((UITextField *)v).text;
        if (!text.length) text = v.accessibilityValue.length ? nil : v.accessibilityLabel;
        if (text.length) return text;
    }
    return nil;
}

static void IOShowToast(UIWindow *window, NSString *message) {
    UILabel *toast = [UILabel new];
    toast.text = message;
    toast.textColor = UIColor.whiteColor;
    toast.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    toast.textAlignment = NSTextAlignmentCenter;
    toast.backgroundColor = [UIColor colorWithWhite:0.18 alpha:0.95];
    toast.layer.cornerRadius = 18;
    toast.layer.masksToBounds = YES;
    [toast sizeToFit];
    CGSize s = CGSizeMake(toast.bounds.size.width + 36, 36);
    toast.frame = CGRectMake((window.bounds.size.width - s.width) / 2,
                             window.bounds.size.height - window.safeAreaInsets.bottom - 120, s.width, s.height);
    toast.alpha = 0;
    [window addSubview:toast];
    [UIView animateWithDuration:0.2 animations:^{ toast.alpha = 1; } completion:^(BOOL done) {
        [UIView animateWithDuration:0.3 delay:1.2 options:0 animations:^{ toast.alpha = 0; }
                         completion:^(BOOL d) { [toast removeFromSuperview]; }];
    }];
}

@interface IOCopyGesture : NSObject
@end
@implementation IOCopyGesture
+ (instancetype)shared { static IOCopyGesture *g; static dispatch_once_t o; dispatch_once(&o, ^{ g = [IOCopyGesture new]; }); return g; }
- (void)fire:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan || !IOPrefGet(IOPrefCopyText)) return;
    UIWindow *window = (UIWindow *)g.view;
    UIView *hit = [window hitTest:[g locationInView:window] withEvent:nil];
    NSString *text = IOTextOfView(hit);
    if (!text.length) return;
    UIPasteboard.generalPasteboard.string = text;
    IOShowToast(window, @"Copied");
}
@end

static const void *kCopyGestureKey = &kCopyGestureKey;

static void IOInstallCopyGesture(UIWindow *window) {
    if (!window || objc_getAssociatedObject(window, kCopyGestureKey)) return;
    UILongPressGestureRecognizer *g =
        [[UILongPressGestureRecognizer alloc] initWithTarget:[IOCopyGesture shared] action:@selector(fire:)];
    g.numberOfTouchesRequired = 2;
    g.minimumPressDuration = 0.6;
    g.cancelsTouchesInView = NO;
    g.delaysTouchesEnded = NO;
    [window addGestureRecognizer:g];
    objc_setAssociatedObject(window, kCopyGestureKey, g, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

%group CopyText
%hook UIWindow
- (void)becomeKeyWindow {
    %orig;
    IOInstallCopyGesture(self);
}
- (void)makeKeyAndVisible {
    %orig;
    IOInstallCopyGesture(self);
}
%end
%end

%ctor {
    @autoreleasepool {
        if (!IOIsInstagramApp()) return;
        if (IOSafeModeLevel() == IOSafeLevelDisabled) return;
        %init(CopyText);
        IOModMark(IOModCopyText);
    }
}
