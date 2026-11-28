# InstaBlack

Tweak OLED (noir pur #000000) pour Instagram, sous forme de `.dylib` (Theos / Logos).

**Statut : squelette non compilé et non testé.** Cible : Instagram 457.0.0 (`com.burbn.instagram`).

- Mode sombre forcé (`overrideUserInterfaceStyle`)
- Recoloration conservatrice des fonds sombres des vues Instagram
- Réglages dans `Preferences.m` (menu intégré à venir)

## Compilation
`./build.sh` (Theos requis), puis injecter `InstaBlack.dylib` dans l'IPA avec Feather (ElleKit/Substitute).

## À faire
Dumper les méthodes réelles (`IGColorProvider`, onglets, DM), clavier OLED, menu de réglages.
