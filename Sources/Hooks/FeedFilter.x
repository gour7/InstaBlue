// Feed filter: removes ads, suggestions, Threads and Facebook units from Instagram's lists.
//
// Instagram's lists are built with IGListKit (open source). Each list asks its data source for
// its objects through -objectsForListAdapter:. When a data source is attached to an IGListAdapter,
// InstaBlue wraps that method once per class and drops unwanted objects from the returned array,
// before IGListKit diffs or displays anything, so the list stays consistent.
//
// Objects are recognised by their class name (models of injected units have explicit names in
// Instagram 457) and, for ads, by an "isSponsored"/"isAd" getter when the model has one.
#import <UIKit/UIKit.h>
#import "../Core/IOEnv.h"
#import <objc/runtime.h>
#import "../Core/SafeMode.h"
#import "../Core/Prefs.h"
#import "../Core/Mods.h"

typedef NS_OPTIONS(NSUInteger, IOUnit) {
    IOUnitNone        = 0,
    IOUnitAd          = 1 << 0,
    IOUnitSuggestion  = 1 << 1,
    IOUnitThreads     = 1 << 2,
    IOUnitFacebook    = 1 << 3,
};

static unsigned sRemoved[4];
unsigned IOFeedFilterRemoved(NSUInteger index) { return index < 4 ? sRemoved[index] : 0; }

// Words that mark an injected feed unit (not a settings or account model).
static BOOL IOIsFeedUnitWord(const char *n) {
    return strstr(n, "Netego") || strstr(n, "Upsell") || strstr(n, "InFeed") || strstr(n, "FeedUnit") ||
           strstr(n, "FeedItem") || strstr(n, "Unit") || strstr(n, "Card") || strstr(n, "Promo");
}

// Rules checked against Instagram 457's ~60 000 class names: ads 89 classes, suggestions 279,
// Threads 85 (Threads / "Barcelona" feed units and upsells only), Facebook 74 (cross-posting and
// Facebook upsells only; account, audience and privacy models are never matched).
static IOUnit IOUnitForClassName(const char *n) {
    if ((strstr(n, "Threads") || strstr(n, "Barcelona")) && IOIsFeedUnitWord(n) && !strstr(n, "IGDirect"))
        return IOUnitThreads;
    if ((strncmp(n, "IGAd", 4) == 0 && n[4] >= 'A' && n[4] <= 'Z' &&
         (strstr(n, "Item") || strstr(n, "Wrapper"))) || strstr(n, "Sponsored") ||
        // Reels ("Sundial") ad units: mid-cards, multi-ads cells, ad-for-ad sections.
        (strstr(n, "SundialAd") && (strstr(n, "ItemModel") || strstr(n, "CellModel") || strstr(n, "Ad4Ad"))))
        return IOUnitAd;
    if ((strstr(n, "Facebook") || strstr(n, "FBXPost") || strstr(n, "Crosspost") || strstr(n, "CrossPost") ||
         strstr(n, "Xposting")) && IOIsFeedUnitWord(n) &&
        !strstr(n, "Audience") && !strstr(n, "Destination") && !strstr(n, "Privacy") && !strstr(n, "Setting"))
        return IOUnitFacebook;
    if (strstr(n, "Netego") || strstr(n, "SuggestedUser") || strstr(n, "SuggestedAccount") ||
        // "Suggested for you" on profiles: Instagram calls it profile chaining.
        (strstr(n, "Chaining") && strstr(n, "Model") && (strstr(n, "Profile") || strstr(n, "User"))))
        return IOUnitSuggestion;
    return IOUnitNone;
}

// Per-class cache (class name and its first superclasses), keyed by Class pointer.
static IOUnit IOUnitForClass(Class cls) {
    static CFMutableDictionaryRef cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = CFDictionaryCreateMutable(NULL, 0, NULL, NULL); });
    const void *cached = CFDictionaryGetValue(cache, (__bridge const void *)cls);
    if (cached) return (IOUnit)((uintptr_t)cached - 1);
    IOUnit unit = IOUnitNone;
    Class c = cls;
    for (int i = 0; c && i < 3 && unit == IOUnitNone; i++, c = class_getSuperclass(c))
        unit = IOUnitForClassName(class_getName(c));
    CFDictionarySetValue(cache, (__bridge const void *)cls, (const void *)(uintptr_t)(unit + 1));
    return unit;
}

// Calls a no-argument BOOL getter only if the object really has one.
static BOOL IOBoolGetter(id obj, SEL sel) {
    Method m = class_getInstanceMethod(object_getClass(obj), sel);
    if (!m || method_getNumberOfArguments(m) != 2) return NO;
    char ret[4] = {0};
    method_getReturnType(m, ret, sizeof(ret));
    if (ret[0] != 'B' && ret[0] != 'c') return NO;
    return ((BOOL (*)(id, SEL))method_getImplementation(m))(obj, sel);
}

static IOUnit IOUnitForObject(id obj) {
    IOUnit unit = IOUnitForClass(object_getClass(obj));
    if (unit == IOUnitNone && (IOBoolGetter(obj, @selector(isSponsored)) || IOBoolGetter(obj, @selector(isAd))))
        unit = IOUnitAd;
    return unit;
}

static IOUnit IOEnabledUnits(void) {
    IOUnit units = IOUnitNone;
    if (IOPrefGet(IOPrefHideAds))         units |= IOUnitAd;
    if (IOPrefGet(IOPrefHideSuggestions)) units |= IOUnitSuggestion;
    if (IOPrefGet(IOPrefHideThreads))     units |= IOUnitThreads;
    if (IOPrefGet(IOPrefHideFacebook))    units |= IOUnitFacebook;
    return units;
}

static NSArray *IOFilterObjects(NSArray *objects) {
    IOUnit enabled = IOEnabledUnits();
    if (!enabled || ![objects isKindOfClass:[NSArray class]] || objects.count == 0) return objects;
    NSMutableArray *kept = nil;
    NSUInteger i = 0;
    for (id obj in objects) {
        IOUnit unit = obj ? IOUnitForObject(obj) : IOUnitNone;
        if (unit & enabled) {
            if (!kept) kept = [[objects subarrayWithRange:NSMakeRange(0, i)] mutableCopy];
            sRemoved[__builtin_ctz((unsigned)unit)]++;
        } else if (kept) {
            [kept addObject:obj];
        }
        i++;
    }
    return kept ?: objects;
}

// Wraps -objectsForListAdapter: once per implementing class.
static void IOWrapDataSource(id dataSource) {
    if (!dataSource) return;
    SEL sel = @selector(objectsForListAdapter:);
    Method m = class_getInstanceMethod(object_getClass(dataSource), sel);
    if (!m) return;

    static NSMutableSet<NSValue *> *wrapped;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ wrapped = [NSMutableSet set]; });
    NSValue *key = [NSValue valueWithPointer:m];   // the Method of the class that implements it
    @synchronized (wrapped) {
        if ([wrapped containsObject:key]) return;
        [wrapped addObject:key];
    }
    IMP original = method_getImplementation(m);
    method_setImplementation(m, imp_implementationWithBlock(^NSArray *(id self_, id adapter) {
        NSArray *objects = ((NSArray *(*)(id, SEL, id))original)(self_, sel, adapter);
        @try { return IOFilterObjects(objects); } @catch (__unused NSException *e) { return objects; }
    }));
}

@interface IGListAdapter : NSObject
@property (nonatomic, weak) id dataSource;
@end

%group FeedFilter
%hook IGListAdapter
- (void)setDataSource:(id)dataSource {
    IOWrapDataSource(dataSource);
    %orig;
}
%end
%end

%ctor {
    @autoreleasepool {
        if (!IOIsInstagramApp()) return;
        if (IOSafeModeLevel() != IOSafeLevelNormal) return;   // turned off by crash protection
        if (!objc_getClass("IGListAdapter")) return;
        %init(FeedFilter);
        IOModMark(IOModFeedFilter);
    }
}
