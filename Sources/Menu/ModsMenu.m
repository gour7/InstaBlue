#import "ModsMenu.h"
#import "../Core/Mods.h"
#import "../Core/Prefs.h"
#import "../Core/Extras.h"
#import "../Core/SafeMode.h"

#ifndef IO_VERSION
#define IO_VERSION "dev"
#endif

static NSString *const kRepoURL = @"https://github.com/userinda12/InstaBlue";
// Instagram version the color values were measured on.
static NSString *const kTestedInstagram = @"457.";

typedef NS_ENUM(NSInteger, IOSection) {
    IOSectionStatus, IOSectionFeatures, IOSectionRecovery, IOSectionTheme, IOSectionGlass, IOSectionFeed, IOSectionSideload, IOSectionCredits, IOSectionCount
};

static NSString *IOInstagramVersion(void) {
    return NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"?";
}

static NSString *IOSafeModeText(void) {
    switch (IOSafeModeLevel()) {
        case IOSafeLevelNormal:   return @"Normal";
        case IOSafeLevelNoRisky:  return @"Reduced (crash protection)";
        case IOSafeLevelDisabled: return @"Disabled (crash protection)";
    }
    return @"?";
}

@interface IOModsMenuController : UITableViewController
@end

@implementation IOModsMenuController {
    BOOL _restartNeeded;
}

- (instancetype)init {
    if ((self = [super initWithStyle:UITableViewStyleInsetGrouped])) self.title = @"InstaBlue";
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

#pragma mark Table structure

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return IOSectionCount; }

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case IOSectionStatus:   return 3;
        case IOSectionFeatures: return IOPrefCount;
        case IOSectionRecovery: return 2;
        case IOSectionTheme:    return IOModFirstGlass;
        case IOSectionGlass:    return IOModFirstFeed - IOModFirstGlass;
        case IOSectionFeed:     return IOModFirstSideload - IOModFirstFeed;
        case IOSectionSideload: return IOModCount - IOModFirstSideload;
        case IOSectionCredits:  return 3;
        default:                return 0;
    }
}

- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case IOSectionStatus:   return @"Status";
        case IOSectionFeatures: return @"Features";
        case IOSectionRecovery: return @"Recovery";
        case IOSectionTheme:    return @"Black theme · active hooks";
        case IOSectionGlass:    return @"Liquid Glass off · active hooks";
        case IOSectionFeed:     return @"Feed & tools · active hooks";
        case IOSectionSideload: return @"Sideloading · active hooks";
        case IOSectionCredits:  return @"Credits";
        default:                return nil;
    }
}

- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)section {
    switch (section) {
        case IOSectionStatus:
            return [IOInstagramVersion() hasPrefix:kTestedInstagram] ? nil
                : @"This Instagram version has not been tested with InstaBlue: some screens may stay gray.";
        case IOSectionFeatures:
            return _restartNeeded ? @"Restart Instagram to apply the black theme and Liquid Glass changes."
                                  : @"Black theme and Liquid Glass changes apply after restarting Instagram.";
        case IOSectionRecovery:
            return @"If Instagram misbehaves, turn everything off and restart it, then re-enable features one by one.";
        case IOSectionCredits:
            return @"InstaBlue is an independent project, not affiliated with Instagram, Meta or Apple.\n"
                    "Open this menu: tap Home three times, or long-press anywhere with three fingers.";
        default:
            return nil;
    }
}

#pragma mark Cells

- (UITableViewCell *)cellWithStyle:(UITableViewCellStyle)style {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:style reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.detailTextLabel.textColor = UIColor.secondaryLabelColor;
    cell.detailTextLabel.numberOfLines = 0;
    return cell;
}

- (void)setStatusIcon:(BOOL)on cell:(UITableViewCell *)cell {
    UIImageView *icon = [[UIImageView alloc] initWithImage:
        [UIImage systemImageNamed:on ? @"checkmark.circle.fill" : @"minus.circle"]];
    icon.tintColor = on ? UIColor.systemGreenColor : UIColor.tertiaryLabelColor;
    cell.accessoryView = icon;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    switch (ip.section) {
        case IOSectionStatus: {
            UITableViewCell *cell = [self cellWithStyle:UITableViewCellStyleValue1];
            if (ip.row == 0) {
                cell.textLabel.text = @"Version";
                cell.detailTextLabel.text = @IO_VERSION;
            } else if (ip.row == 1) {
                BOOL tested = [IOInstagramVersion() hasPrefix:kTestedInstagram];
                cell.textLabel.text = @"Instagram";
                cell.detailTextLabel.text = [IOInstagramVersion() stringByAppendingString:tested ? @" · tested" : @" · untested"];
                cell.detailTextLabel.textColor = tested ? UIColor.systemGreenColor : UIColor.systemOrangeColor;
            } else {
                cell.textLabel.text = @"Safe mode";
                cell.detailTextLabel.text = IOSafeModeText();
                cell.detailTextLabel.textColor = IOSafeModeLevel() == IOSafeLevelNormal
                    ? UIColor.systemGreenColor : UIColor.systemOrangeColor;
            }
            return cell;
        }
        case IOSectionFeatures: {
            IOPref pref = (IOPref)ip.row;
            UITableViewCell *cell = [self cellWithStyle:UITableViewCellStyleSubtitle];
            cell.textLabel.text = IOPrefTitle(pref);
            cell.detailTextLabel.text = IOPrefNeedsRestart(pref)
                ? [IOPrefDetail(pref) stringByAppendingString:@" · restart"] : IOPrefDetail(pref);
            UISwitch *toggle = [UISwitch new];
            toggle.on = IOPrefGet(pref);
            toggle.tag = pref;
            [toggle addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = toggle;
            return cell;
        }
        case IOSectionRecovery: {
            UITableViewCell *cell = [self cellWithStyle:UITableViewCellStyleDefault];
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.textLabel.text = ip.row == 0 ? @"Turn everything off" : @"Reset to defaults";
            cell.textLabel.textColor = ip.row == 0 ? UIColor.systemRedColor : UIColor.systemBlueColor;
            return cell;
        }
        case IOSectionTheme:
        case IOSectionGlass:
        case IOSectionFeed:
        case IOSectionSideload: {
            IOMod mod = (IOMod)(ip.section == IOSectionSideload ? IOModFirstSideload + ip.row
                              : ip.section == IOSectionFeed ? IOModFirstFeed + ip.row
                              : ip.section == IOSectionGlass ? IOModFirstGlass + ip.row : ip.row);
            BOOL on = IOModIsActive(mod);
            UITableViewCell *cell = [self cellWithStyle:UITableViewCellStyleSubtitle];
            cell.textLabel.text = IOModTitle(mod);
            cell.detailTextLabel.text = IOModDetail(mod);
            cell.textLabel.textColor = on ? UIColor.labelColor : UIColor.tertiaryLabelColor;
            [self setStatusIcon:on cell:cell];
            return cell;
        }
        default: {
            UITableViewCell *cell = [self cellWithStyle:UITableViewCellStyleSubtitle];
            if (ip.row == 0) {
                cell.textLabel.text = @"InstaBlue";
                cell.detailTextLabel.text = @"Pure black theme, Liquid Glass off and more for Instagram";
            } else if (ip.row == 1) {
                cell.textLabel.text = @"Made by userinda12";
                cell.detailTextLabel.text = @"Built with Theos and Logos";
            } else {
                cell.textLabel.text = @"Source code on GitHub";
                cell.textLabel.textColor = UIColor.systemBlueColor;
                cell.detailTextLabel.text = @"github.com/userinda12/InstaBlue";
                cell.selectionStyle = UITableViewCellSelectionStyleDefault;
                cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            }
            return cell;
        }
    }
}

- (void)toggleChanged:(UISwitch *)toggle {
    IOPref pref = (IOPref)toggle.tag;
    IOPrefSet(pref, toggle.on);
    if (IOPrefNeedsRestart(pref) && !_restartNeeded) {
        _restartNeeded = YES;
        [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:IOSectionFeatures]
                      withRowAnimation:UITableViewRowAnimationNone];
    }
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == IOSectionRecovery) {
        if (ip.row == 0) IOPrefTurnEverythingOff(); else IOPrefResetToDefaults();
        _restartNeeded = YES;
        [tv reloadSections:[NSIndexSet indexSetWithIndex:IOSectionFeatures] withRowAnimation:UITableViewRowAnimationAutomatic];
        return;
    }
    if (ip.section == IOSectionCredits && ip.row == 2)
        [UIApplication.sharedApplication openURL:[NSURL URLWithString:kRepoURL] options:@{} completionHandler:nil];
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
    IOPlayHaptic(^{
        [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium] impactOccurred];
    });
    [top presentViewController:nav animated:YES completion:nil];
}
@end
