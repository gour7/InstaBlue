#import <UIKit/UIKit.h>

// Moteur de coloration OLED : décide quoi recolorer, et calcule la nouvelle couleur.
@interface OLEDManager : NSObject
+ (instancetype)shared;

// Retourne une couleur noire pure (adaptative) si `color` est un fond sombre à recolorer,
// sinon nil (= ne rien changer). Idempotent : repasser le résultat renvoie nil.
- (UIColor *)remappedColorForColor:(UIColor *)color view:(UIView *)view;

// Applique le mode sombre forcé sur une fenêtre (API publique overrideUserInterfaceStyle).
- (void)applyForcedStyleToWindow:(UIWindow *)window;
@end
