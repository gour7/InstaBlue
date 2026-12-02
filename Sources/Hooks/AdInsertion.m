// Ad insertion off: stories, between Reels swipes ("instream"), main feed, search.
//
// Ads that are not part of a list (stories, the Reels pager) are added by dedicated insertion
// components, whose class names say so (IGStoryAdInsertionDataSource, IGSundialFeedInstreamAds…,
// IGMainFeedAdInsertion…, IGSearchTopSerpAdInsertion…). In those classes only, BOOL methods that
// ask whether to insert / show an ad ("should…", "can…", "is…Enabled", "is…Eligible"…) answer NO.
//
// Nothing else is touched: no other class, no method returning anything but a BOOL. Suggested-user
// cards between stories (IGStorySUMidcardInjectionHelper…) follow the "Hide suggestions" switch.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <string.h>
#import "../Core/IOEnv.h"
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

static unsigned sPatched;
unsigned IOAdInsertionPatched(void) { return sPatched; }

typedef enum { IOInsertNone, IOInsertAd, IOInsertSuggestion } IOInsertKind;

static IOInsertKind IOKindForClassName(const char *n) {
    if (strstr(n, "Debug") || strstr(n, "Track") || strstr(n, "Logg")) return IOInsertNone;
    if (strstr(n, "Midcard") && (strstr(n, "SU") || strstr(n, "Suggest")) && strstr(n, "Inject"))
        return IOInsertSuggestion;
    if (strstr(n, "AdInsertion") || strstr(n, "AdInjection") || strstr(n, "AdsInjection") ||
        strstr(n, "InstreamAd") || strstr(n, "MidcardAd"))
        return IOInsertAd;
    return IOInsertNone;
}

// "Should I insert / show an ad?" questions.
static BOOL IOIsInsertionQuestion(const char *sel) {
    BOOL question = strncmp(sel, "should", 6) == 0 || strncmp(sel, "can", 3) == 0 ||
                    strncmp(sel, "is", 2) == 0 || strncmp(sel, "has", 3) == 0;
    if (!question) return NO;
    return strstr(sel, "Ad") || strstr(sel, "Insert") || strstr(sel, "Inject") || strstr(sel, "Eligib") ||
           strstr(sel, "Enabled") || strstr(sel, "Show") || strstr(sel, "Display") || strstr(sel, "Midcard");
}

static IMP sReturnNO;

static void IOPatchClass(Class cls) {
    unsigned int n = 0;
    Method *methods = class_copyMethodList(cls, &n);   // the class's own methods only
    for (unsigned int i = 0; i < n; i++) {
        char ret[4] = {0};
        method_getReturnType(methods[i], ret, sizeof(ret));
        if (ret[0] != 'B' && ret[0] != 'c') continue;
        if (!IOIsInsertionQuestion(sel_getName(method_getName(methods[i])))) continue;
        method_setImplementation(methods[i], sReturnNO);
        sPatched++;
    }
    free(methods);
}

__attribute__((constructor)) static void IOAdInsertionInit(void) {
    @autoreleasepool {
        if (!IOIsInstagramApp() || IOSafeModeLevel() != IOSafeLevelNormal) return;
        BOOL ads = IOPrefGet(IOPrefHideAds), suggestions = IOPrefGet(IOPrefHideSuggestions);
        if (!ads && !suggestions) return;

        // Returns NO whatever the arguments (they are ignored; BOOL comes back in w0).
        sReturnNO = imp_implementationWithBlock(^BOOL(__unused id s) { return NO; });

        const char *appPath = NSBundle.mainBundle.bundlePath.fileSystemRepresentation;
        size_t appLen = strlen(appPath);
        unsigned int imageCount = 0;
        const char **images = objc_copyImageNames(&imageCount);
        for (unsigned int i = 0; i < imageCount; i++) {
            if (strncmp(images[i], appPath, appLen) != 0) continue;
            unsigned int classCount = 0;
            const char **names = objc_copyClassNamesForImage(images[i], &classCount);
            for (unsigned int j = 0; j < classCount; j++) {
                IOInsertKind kind = IOKindForClassName(names[j]);
                if (kind == IOInsertNone) continue;
                if ((kind == IOInsertAd && !ads) || (kind == IOInsertSuggestion && !suggestions)) continue;
                Class cls = objc_getClass(names[j]);
                if (!cls) continue;
                IOPatchClass(cls);
                IOPatchClass(object_getClass(cls));
            }
            free(names);
        }
        free(images);
        IOModMark(IOModAdInsertion);
    }
}
