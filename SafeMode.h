#import <Foundation/Foundation.h>

// Mode sans échec : si Instagram plante plusieurs fois de suite au démarrage,
// les hooks à risque sont désactivés automatiquement (remis à zéro à chaque nouvelle version).
typedef NS_ENUM(NSInteger, IOSafeLevel) {
    IOSafeLevelNormal   = 0,   // tout actif
    IOSafeLevelNoRisky  = 1,   // palette d'Instagram + calques désactivés
    IOSafeLevelDisabled = 2,   // tweak entièrement désactivé
};

IOSafeLevel IOSafeModeLevel(void);
