#import <UIKit/UIKit.h>

// Moteur de coloration OLED : décide quoi recolorer, et calcule la nouvelle couleur.
@interface OLEDManager : NSObject
+ (instancetype)shared;

// Retourne une couleur de remplacement (noir pur, ou gris très sombre pour les bulles de DM reçues)
// si `color` est un fond sombre à recolorer, sinon nil. Idempotent.
- (UIColor *)remappedColorForColor:(UIColor *)color view:(UIView *)view;

// Repasse les fonds d'une hiérarchie de vues par le filtre (utile quand la hiérarchie
// n'était pas encore connue au moment du premier setBackgroundColor:).
- (void)refreshBackgroundsInTree:(UIView *)root depth:(NSInteger)depth;

// Applique le mode sombre forcé sur une fenêtre (API publique overrideUserInterfaceStyle).
- (void)applyForcedStyleToWindow:(UIWindow *)window;
@end
