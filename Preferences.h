#import <Foundation/Foundation.h>

// Réglages persistés dans NSUserDefaults (sandbox d'Instagram uniquement).
@interface IBPreferences : NSObject
@property (class, nonatomic) BOOL oledEnabled;     // thème OLED
@property (class, nonatomic) BOOL forceDark;       // mode sombre forcé
@property (class, nonatomic) BOOL dmTheme;         // thème OLED des DM
@property (class, nonatomic) BOOL keyboardOLED;    // clavier sombre
@property (class, nonatomic) BOOL fullOLED;        // OLED vs Full OLED
+ (void)resetToDefaults;
@end
