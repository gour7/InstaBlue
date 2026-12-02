// Keychain fix — keeps Instagram logged in after the IPA was re-signed.
//
// Instagram stores its session in the keychain under access groups that belong to Meta's team
// (e.g. "XXXXXXXXXX.com.burbn.instagram"). A re-signed IPA runs under another team, so those
// groups are not in its entitlements: every keychain read or write fails and Instagram asks you
// to log in again at each launch.
//
// Fix: find this app's own team prefix once (from a probe item), then, whenever Instagram asks
// for an access group of ANOTHER team, drop that group from the query so iOS uses the app's own
// default group. When the IPA keeps its original signature (jailbreak), the prefixes match and
// nothing is changed.
#import <Foundation/Foundation.h>
#import <Security/Security.h>
#include <dlfcn.h>
#import "../Core/IOEnv.h"
#import "../Core/IORebind.h"
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

static OSStatus (*sOrigAdd)(CFDictionaryRef, CFTypeRef *);
static OSStatus (*sOrigCopy)(CFDictionaryRef, CFTypeRef *);
static OSStatus (*sOrigUpdate)(CFDictionaryRef, CFDictionaryRef);
static OSStatus (*sOrigDelete)(CFDictionaryRef);

static NSString *sTeamPrefix;   // e.g. "ABCDE12345"; nil if it could not be determined
static unsigned sRewrites;

// Reads this app's default access group from a throw-away generic password item.
static void IOFindTeamPrefix(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSDictionary *probe = @{(__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
                                (__bridge id)kSecAttrService: @"com.instablue.keychain-probe",
                                (__bridge id)kSecAttrAccount: @"probe"};
        NSMutableDictionary *add = [probe mutableCopy];
        add[(__bridge id)kSecValueData] = [@"1" dataUsingEncoding:NSUTF8StringEncoding];
        add[(__bridge id)kSecReturnAttributes] = @YES;
        CFTypeRef result = NULL;
        OSStatus status = sOrigAdd((__bridge CFDictionaryRef)add, &result);
        if (status == errSecDuplicateItem) {
            NSMutableDictionary *query = [probe mutableCopy];
            query[(__bridge id)kSecReturnAttributes] = @YES;
            status = sOrigCopy((__bridge CFDictionaryRef)query, &result);
        }
        if (status == errSecSuccess && result) {
            NSDictionary *attrs = (__bridge_transfer NSDictionary *)result;
            NSString *group = attrs[(__bridge id)kSecAttrAccessGroup];
            NSRange dot = [group rangeOfString:@"."];
            if (dot.location != NSNotFound && dot.location > 0) sTeamPrefix = [group substringToIndex:dot.location];
        } else if (result) {
            CFRelease(result);
        }
        sOrigDelete((__bridge CFDictionaryRef)probe);
    });
}

// Returns a copy of `dict` without a foreign access group, or NULL when nothing must change.
static CFDictionaryRef IOWithoutForeignGroup(CFDictionaryRef dict) CF_RETURNS_RETAINED {
    if (!dict) return NULL;
    NSDictionary *d = (__bridge NSDictionary *)dict;
    NSString *group = d[(__bridge id)kSecAttrAccessGroup];
    if (![group isKindOfClass:[NSString class]]) return NULL;
    IOFindTeamPrefix();
    if (!sTeamPrefix || [group hasPrefix:[sTeamPrefix stringByAppendingString:@"."]]) return NULL;
    NSMutableDictionary *copy = [d mutableCopy];
    [copy removeObjectForKey:(__bridge id)kSecAttrAccessGroup];
    sRewrites++;
    return (__bridge_retained CFDictionaryRef)copy;
}

static OSStatus IOSecItemAdd(CFDictionaryRef attributes, CFTypeRef *result) {
    CFDictionaryRef fixed = IOWithoutForeignGroup(attributes);
    OSStatus status = sOrigAdd(fixed ?: attributes, result);
    if (fixed) CFRelease(fixed);
    return status;
}

static OSStatus IOSecItemCopyMatching(CFDictionaryRef query, CFTypeRef *result) {
    CFDictionaryRef fixed = IOWithoutForeignGroup(query);
    OSStatus status = sOrigCopy(fixed ?: query, result);
    if (fixed) CFRelease(fixed);
    return status;
}

static OSStatus IOSecItemUpdate(CFDictionaryRef query, CFDictionaryRef attributes) {
    CFDictionaryRef fixedQuery = IOWithoutForeignGroup(query);
    CFDictionaryRef fixedAttrs = IOWithoutForeignGroup(attributes);
    OSStatus status = sOrigUpdate(fixedQuery ?: query, fixedAttrs ?: attributes);
    if (fixedQuery) CFRelease(fixedQuery);
    if (fixedAttrs) CFRelease(fixedAttrs);
    return status;
}

static OSStatus IOSecItemDelete(CFDictionaryRef query) {
    CFDictionaryRef fixed = IOWithoutForeignGroup(query);
    OSStatus status = sOrigDelete(fixed ?: query);
    if (fixed) CFRelease(fixed);
    return status;
}

unsigned IOKeychainFixRewrites(void) { return sRewrites; }
NSString *IOKeychainFixTeam(void) { return sTeamPrefix; }

// Instagram's own binaries only (main executable and embedded frameworks), never InstaBlue itself.
static char sAppPath[1024];
static char sSelfPath[1024];
static bool IOIsInstagramImage(const char *path) {
    return strncmp(path, sAppPath, strlen(sAppPath)) == 0 && strcmp(path, sSelfPath) != 0;
}

__attribute__((constructor)) static void IOKeychainFixInit(void) {
    @autoreleasepool {
        if (!IOIsInstagramApp()) return;
        if (IOSafeModeLevel() == IOSafeLevelDisabled || !IOPrefGet(IOPrefKeychainFix)) return;

        sOrigAdd    = dlsym(RTLD_DEFAULT, "SecItemAdd");
        sOrigCopy   = dlsym(RTLD_DEFAULT, "SecItemCopyMatching");
        sOrigUpdate = dlsym(RTLD_DEFAULT, "SecItemUpdate");
        sOrigDelete = dlsym(RTLD_DEFAULT, "SecItemDelete");
        if (!sOrigAdd || !sOrigCopy || !sOrigUpdate || !sOrigDelete) return;

        strlcpy(sAppPath, NSBundle.mainBundle.bundlePath.fileSystemRepresentation, sizeof(sAppPath));
        strlcat(sAppPath, "/", sizeof(sAppPath));
        Dl_info info;
        if (dladdr((const void *)&IOKeychainFixInit, &info) && info.dli_fname)
            strlcpy(sSelfPath, info.dli_fname, sizeof(sSelfPath));

        static const IORebinding rebindings[] = {
            {"SecItemAdd",          (void *)IOSecItemAdd},
            {"SecItemCopyMatching", (void *)IOSecItemCopyMatching},
            {"SecItemUpdate",       (void *)IOSecItemUpdate},
            {"SecItemDelete",       (void *)IOSecItemDelete},
        };
        IORebindSymbols(rebindings, 4, IOIsInstagramImage);
        IOModMark(IOModKeychainFix);
    }
}
