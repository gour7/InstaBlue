// Sideload fix — a re-signed App Store IPA no longer looks like a TestFlight beta.
//
// Apps tell App Store, TestFlight and other installs apart with two local signals:
//   - the receipt URL: App Store builds use ".../StoreKit/receipt", TestFlight builds use
//     ".../StoreKit/sandboxReceipt". iOS also gives "sandboxReceipt" to every app installed
//     outside the App Store, so a sideloaded IPA is reported as a beta;
//   - "embedded.mobileprovision": only present in apps signed with a provisioning profile
//     (development, ad hoc, enterprise, sideloaded), never in App Store builds.
// Instagram then treats the sideloaded app as an expired beta: after login it shows its
// "update the beta" screen and closes.
//
// Fix: the receipt URL keeps its folder but ends in "receipt", and lookups of the main bundle's
// embedded.mobileprovision answer "not found". Nothing else is changed: no Info.plist,
// configuration, account or network logic.
//
// App groups: Instagram shares files with its extensions in Meta's app group containers. A
// re-signed IPA usually does not get those groups, so iOS answers nil and Instagram crashes
// when it writes there (typically right after login). When iOS has no container for a group,
// a private folder inside the app's own Library is returned instead.
#import <Foundation/Foundation.h>
#import "../Core/IOEnv.h"
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

static unsigned sHidden;   // lookups answered as App Store
static unsigned sGroups;   // app group containers replaced by a private folder

static BOOL IOIsProvisionName(NSString *name, NSString *ext) {
    if (![name isKindOfClass:[NSString class]]) return NO;
    if ([ext isKindOfClass:[NSString class]] && ext.length)
        return [name isEqualToString:@"embedded"] && [ext isEqualToString:@"mobileprovision"];
    return [name isEqualToString:@"embedded.mobileprovision"];
}

static BOOL IOIsProvisionPath(NSString *path) {
    if (![path isKindOfClass:[NSString class]] || path.length < 24) return NO;
    if (![path hasSuffix:@"embedded.mobileprovision"]) return NO;
    sHidden++;
    return YES;
}

%group SideloadFix

%hook NSBundle
- (NSURL *)appStoreReceiptURL {
    NSURL *url = %orig;
    if (self != NSBundle.mainBundle || ![url.lastPathComponent isEqualToString:@"sandboxReceipt"]) return url;
    sHidden++;
    return [url.URLByDeletingLastPathComponent URLByAppendingPathComponent:@"receipt"];
}
- (NSString *)pathForResource:(NSString *)name ofType:(NSString *)ext {
    if (self == NSBundle.mainBundle && IOIsProvisionName(name, ext)) { sHidden++; return nil; }
    return %orig;
}
- (NSURL *)URLForResource:(NSString *)name withExtension:(NSString *)ext {
    if (self == NSBundle.mainBundle && IOIsProvisionName(name, ext)) { sHidden++; return nil; }
    return %orig;
}
%end

%hook NSFileManager
- (BOOL)fileExistsAtPath:(NSString *)path {
    if (IOIsProvisionPath(path)) return NO;
    return %orig;
}
- (BOOL)fileExistsAtPath:(NSString *)path isDirectory:(BOOL *)isDirectory {
    if (IOIsProvisionPath(path)) return NO;
    return %orig;
}
- (NSData *)contentsAtPath:(NSString *)path {
    if (IOIsProvisionPath(path)) return nil;
    return %orig;
}
- (NSURL *)containerURLForSecurityApplicationGroupIdentifier:(NSString *)groupIdentifier {
    NSURL *url = %orig;
    if (url || ![groupIdentifier isKindOfClass:[NSString class]] || !groupIdentifier.length) return url;
    NSString *safe = [[groupIdentifier componentsSeparatedByString:@"/"] componentsJoinedByString:@"_"];
    NSURL *library = [self URLsForDirectory:NSLibraryDirectory inDomains:NSUserDomainMask].firstObject;
    if (!library) return nil;
    NSURL *dir = [[library URLByAppendingPathComponent:@"InstaBlueAppGroups" isDirectory:YES]
                  URLByAppendingPathComponent:safe isDirectory:YES];
    [self createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:NULL];
    sGroups++;
    return dir;
}
%end

%hook NSData
+ (instancetype)dataWithContentsOfFile:(NSString *)path {
    if (IOIsProvisionPath(path)) return nil;
    return %orig;
}
+ (instancetype)dataWithContentsOfFile:(NSString *)path options:(NSDataReadingOptions)options error:(NSError **)error {
    if (IOIsProvisionPath(path)) {
        if (error) *error = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadNoSuchFileError userInfo:nil];
        return nil;
    }
    return %orig;
}
- (instancetype)initWithContentsOfFile:(NSString *)path {
    if (IOIsProvisionPath(path)) return nil;
    return %orig;
}
- (instancetype)initWithContentsOfFile:(NSString *)path options:(NSDataReadingOptions)options error:(NSError **)error {
    if (IOIsProvisionPath(path)) {
        if (error) *error = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileReadNoSuchFileError userInfo:nil];
        return nil;
    }
    return %orig;
}
%end

%end // SideloadFix

unsigned IOSideloadFixHidden(void) { return sHidden; }
unsigned IOSideloadFixGroups(void) { return sGroups; }

%ctor {
    @autoreleasepool {
        if (!IOIsInstagramApp()) return;
        if (IOSafeModeLevel() == IOSafeLevelDisabled || !IOPrefGet(IOPrefSideloadFix)) return;
        %init(SideloadFix);
        IOModMark(IOModSideloadFix);
    }
}
