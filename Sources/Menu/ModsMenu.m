#import "ModsMenu.h"
#import "../Core/Mods.h"
#import "../Core/SafeMode.h"
#import <mach-o/dyld.h>

#ifndef IO_VERSION
#define IO_VERSION "dev"
#endif

static NSString *const kRepoURL  = @"https://github.com/userinda12/InstaOled";
// Instagram version the color values were measured on.
static NSString *const kTestedInstagram = @"457.";

typedef NS_ENUM(NSInteger, IOSection) { IOSectionStatus, IOSectionTheme, IOSectionGlass, IOSectionCredits, IOSectionCount };

@interface IOModsMenuController : UITableViewController
@end

@implementation IOModsMenuController

- (instancetype)init {
    if ((self = [super initWithStyle:UITableViewStyleInsetGrouped])) {
        self.title = @"InstaOled";
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.backgroundColor = UIColor.blackColor;
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                      target:self action:@selector(close)];
}

- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return IOSectionCount; }

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case IOSectionStatus:     return 3;
        case IOSectionTheme:      return IOModFirstGlass;
        case IOSectionGlass:      return IOModCount - IOModFirstGlass;
        case IOSectionCredits:    return 3;
        default:                  return 0;
    }
}

- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case IOSectionStatus:     return @"Status";
        case IOSectionTheme:      return @"Black theme";
        case IOSectionGlass:      return @"Liquid Glass off";
        case IOSectionCredits:    return @"Credits";
        default:                  return nil;
    }
}

- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)section {
    if (section == IOSectionCredits)
        return @"InstaOled is an independent project, not affiliated with Instagram or Meta.";
    if (section == IOSectionStatus) {
        NSString *ig = NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"";
        if (![ig hasPrefix:kTestedInstagram])
            return @"This Instagram version has not been tested with InstaOled: some screens may stay gray.";
        return nil;
    }
    if (section == IOSectionGlass)
        return @"Tap Home four times to open this menu.";
    return nil;
}

static NSString *IOSafeModeText(void) {
    switch (IOSafeModeLevel()) {
        case IOSafeLevelNormal:   return @"Normal";
        case IOSafeLevelNoRisky:  return @"Reduced (crash protection)";
        case IOSafeLevelDisabled: return @"Disabled (crash protection)";
    }
    return @"?";
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.detailTextLabel.textColor = UIColor.secondaryLabelColor;
    cell.detailTextLabel.numberOfLines = 0;

    switch (ip.section) {
        case IOSectionStatus: {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            if (ip.row == 0) {
                cell.textLabel.text = @"Version";
                cell.detailTextLabel.text = @IO_VERSION;
            } else if (ip.row == 1) {
                NSString *ig = NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"?";
                BOOL tested = [ig hasPrefix:kTestedInstagram];
                cell.textLabel.text = @"Instagram";
                cell.detailTextLabel.text = tested ? [ig stringByAppendingString:@" · tested"]
                                                   : [ig stringByAppendingString:@" · untested"];
                cell.detailTextLabel.textColor = tested ? UIColor.systemGreenColor : UIColor.systemOrangeColor;
            } else {
                cell.textLabel.text = @"Safe mode";
                cell.detailTextLabel.text = IOSafeModeText();
                cell.detailTextLabel.textColor = IOSafeModeLevel() == IOSafeLevelNormal
                    ? UIColor.systemGreenColor : UIColor.systemOrangeColor;
            }
            break;
        }
        case IOSectionTheme:
        case IOSectionGlass: {
            IOMod mod = (IOMod)(ip.section == IOSectionGlass ? IOModFirstGlass + ip.row : ip.row);
            BOOL on = IOModIsActive(mod);
            cell.textLabel.text = IOModTitle(mod);
            cell.detailTextLabel.text = IOModDetail(mod);
            cell.textLabel.textColor = on ? UIColor.labelColor : UIColor.tertiaryLabelColor;
            [self setStatusIcon:on cell:cell];
            break;
        }
        case IOSectionCredits: {
            if (ip.row == 0) {
                cell.textLabel.text = @"InstaOled";
                cell.detailTextLabel.text = @"Pure black theme and Liquid Glass off for Instagram";
            } else if (ip.row == 1) {
                cell.textLabel.text = @"Made by userinda12";
                cell.detailTextLabel.text = @"Built with Theos and Logos";
            } else {
                cell.textLabel.text = @"Source code on GitHub";
                cell.textLabel.textColor = UIColor.systemBlueColor;
                cell.detailTextLabel.text = @"github.com/userinda12/InstaOled";
                cell.selectionStyle = UITableViewCellSelectionStyleDefault;
                cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            }
            break;
        }
    }
    return cell;
}

- (void)setStatusIcon:(BOOL)on cell:(UITableViewCell *)cell {
    UIImageView *icon = [[UIImageView alloc] initWithImage:
        [UIImage systemImageNamed:on ? @"checkmark.circle.fill" : @"minus.circle"]];
    icon.tintColor = on ? UIColor.systemGreenColor : UIColor.tertiaryLabelColor;
    cell.accessoryView = icon;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSString *url = nil;
    if (ip.section == IOSectionCredits && ip.row == 2) url = kRepoURL;
    if (url) [UIApplication.sharedApplication openURL:[NSURL URLWithString:url] options:@{} completionHandler:nil];
}
@end

@implementation IOModsMenu

+ (void)presentFromWindow:(UIWindow *)window {
    UIViewController *top = window.rootViewController;
    while (top.presentedViewController) top = top.presentedViewController;
    if (!top) return;
    // Already open: do nothing.
    if ([top isKindOfClass:[UINavigationController class]] &&
        [((UINavigationController *)top).viewControllers.firstObject isKindOfClass:[IOModsMenuController class]]) return;

    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[IOModsMenuController new]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    nav.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    // iOS 15+: half-height sheet with a grabber. Runtime check instead of @available, which needs
    // a compiler-rt symbol (__isOSVersionAtLeast) the Linux toolchain does not ship.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunguarded-availability-new"
    if ([nav respondsToSelector:@selector(sheetPresentationController)]) {
        UISheetPresentationController *sheet = nav.sheetPresentationController;
        sheet.detents = @[UISheetPresentationControllerDetent.mediumDetent,
                          UISheetPresentationControllerDetent.largeDetent];
        sheet.prefersGrabberVisible = YES;
    }
#pragma clang diagnostic pop
    UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    [haptic impactOccurred];
    [top presentViewController:nav animated:YES completion:nil];
}
@end
