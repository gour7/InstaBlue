#import <UIKit/UIKit.h>

// Moteur OLED : décide quelles vues recolorer et renvoie la couleur de remplacement.
@interface OLEDManager : NSObject
+ (instancetype)shared;

// Noir pur (ou gris très sombre pour les bulles de DM reçues) si `color` est un fond
// sombre à recolorer sur `view`, sinon nil. Idempotent.
- (UIColor *)remappedColorForColor:(UIColor *)color view:(UIView *)view;

// Même chose pour une couleur posée directement sur un calque (seuil plus strict). NULL = inchangé.
- (CGColorRef)remappedBackgroundForLayer:(CALayer *)layer color:(CGColorRef)color;

// Couleurs d'un CAGradientLayer avec les arrêts gris foncés passés en noir. nil = inchangé.
- (NSArray *)remappedGradientColors:(NSArray *)colors layer:(CALayer *)layer;

// Repasse les fonds d'une hiérarchie par le filtre (vues créées avant notre hook).
- (void)refreshBackgroundsInTree:(UIView *)root depth:(NSInteger)depth;

// Force le mode sombre sur une fenêtre.
- (void)applyDarkToWindow:(UIWindow *)window;
@end
