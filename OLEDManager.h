#import <UIKit/UIKit.h>

// Moteur OLED : décide quelles vues recolorer et renvoie la couleur de remplacement.
@interface OLEDManager : NSObject
+ (instancetype)shared;

// Noir pur (ou gris très sombre pour les bulles de DM reçues) si `color` est un fond
// sombre à recolorer sur `view`, sinon nil. Idempotent.
- (UIColor *)remappedColorForColor:(UIColor *)color view:(UIView *)view;

// Repasse les fonds d'une hiérarchie par le filtre (vues créées avant notre hook).
- (void)refreshBackgroundsInTree:(UIView *)root depth:(NSInteger)depth;

// Force le mode sombre sur une fenêtre.
- (void)applyDarkToWindow:(UIWindow *)window;
@end
