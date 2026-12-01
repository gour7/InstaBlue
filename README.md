# InstaOled

Thème **OLED** (noir pur `#000000`) pour Instagram (`com.burbn.instagram`). Toujours actif, aucun réglage.

- Mode sombre forcé dans toute l'app
- Fonds gris foncés (`#121212`, `#1C1C1E`…) remplacés par du noir pur
- DM : fond noir, bulles reçues en gris très foncé pour rester lisibles
- Clavier sombre

## Installation

Télécharger la dernière version dans **Releases** (ou l'artefact `InstaOled` du dernier build dans **Actions**).

| Fichier | Usage |
|---|---|
| `InstaOled_x.y.z.dylib` | Sideload : injecter dans l'IPA avec Feather, Sideloadly, Esign… Pas besoin d'injecter Substrate/ElleKit (hooks via le runtime ObjC). |
| `com.instaoled.tweak_x.y.z_iphoneos-arm64.deb` | Jailbreak rootless (Dopamine, palera1n rootless) |
| `com.instaoled.tweak_x.y.z_iphoneos-arm.deb` | Jailbreak rootful |

## Compilation

GitHub Actions compile à chaque push, sous Linux (Theos, toolchain iOS et SDK iOS 16.5 en version figée). Dylib arm64.
Pour publier une release : changer `Version:` dans `control`, puis pousser un tag `vX.Y.Z` (ou lancer le workflow à la main).

En local : `./build.sh` (Theos requis, `THEOS` défini).

## Limites

Les fonds sombres sont détectés d'après leur couleur ; certaines zones peuvent rester grises
(vues système, couleurs posées directement sur le calque). Prochaine étape : cibler les couleurs
de thème d'Instagram à partir d'un dump de l'IPA décryptée.

## Outil de diagnostic

`tools/dump/` contient **InstaOledDump**, une dylib séparée à injecter temporairement
(Release `dump-vX.Y.Z`) :

- au lancement, elle liste les classes de couleurs/thème d'Instagram et ouvre le menu de partage
  avec le fichier `.txt` ;
- appui long à 3 doigts : dump de l'écran affiché (arbre des vues + couleurs de fond).

Les fichiers sont aussi enregistrés dans `Documents/InstaOledDump/`. À retirer une fois le fichier envoyé.
