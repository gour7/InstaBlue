// Where InstaBlue is allowed to run.
#pragma once
#import <Foundation/Foundation.h>

// Instagram's main app only. Some signers inject a dylib into every executable of an IPA,
// including app extensions (share, notifications…), which have no UIApplication: never run there.
static inline BOOL IOIsInstagramApp(void) {
    static BOOL result;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSBundle *main = NSBundle.mainBundle;
        result = [main.bundleIdentifier isEqualToString:@"com.burbn.instagram"] &&
                 [main.bundlePath.pathExtension isEqualToString:@"app"];
    });
    return result;
}
