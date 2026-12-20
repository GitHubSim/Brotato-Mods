# Brotato Tweak Suite (Ethinil-BrotatoTweakSuite)

Petites améliorations d'interface pour Brotato, réunies en **un seul mod**. N'ajoute aucun contenu au jeu.

Remplace les anciens mods **Ethinil-Signature** et **Ethinil-CompactClasses** : ne pas les installer en même temps que BTS (ils sont déclarés incompatibles dans `manifest.json`).

## Modules

| Dossier | Préfixe | Ce que ça fait | Doc |
|---|---|---|---|
| `signature/` | `ethsig_` | Mise en forme des lignes de description : couleurs nommées `[c=nom]`, vrai italique, `[quote]`, `[tr=CLE]`, `[br]`, texte animé | `signature/LISEZMOI.md` |
| `compact_classes/` | `ethcc_` | Les armes de plus de 3 classes ne font plus planter le jeu au survol (tableau compact, « Multiclasse ») | `compact_classes/LISEZMOI.md` |
| `qol/` | `ethqol_` | Petits conforts qui changent un comportement du jeu, sur l'écran du perso : B = Retour aussi en coop ; « bas » ne fait plus le tour de la grille ; écran d'accueil : B = curseur sur « Quitter » | `qol/LISEZMOI.md` |
| `roster/` | `ethro_` | Écran du perso : bouton « Brotato Vanilla » dans la barre des extensions, case « Cacher grisés » (persos des extensions décochées cachés au lieu d'être grisés) | `roster/LISEZMOI.md` |
| `heraldry/` | `ethhd_` | Écran du perso : cadre de chaque case à la couleur de son extension (Vanilla crème) ; gagné en cauchemar → c'est le cadre cauchemar du jeu qui prend la couleur | `heraldry/LISEZMOI.md` |

`mod_main.gd` (à la racine) ne fait que brancher les extensions des modules et charger les palettes Signature.

## Pour les moddeurs

Dans le `manifest.json` de votre mod :

    "dependencies": ["Ethinil-BrotatoTweakSuite"]

- **Couleurs Signature** : une ressource `signature_palette.tres` à la racine de votre mod, avec le script `res://mods-unpacked/Ethinil-BrotatoTweakSuite/signature/ethsig_palette.gd`.
- **Tableau compact des classes sur demande** : méta `ethcc_armes_compactes` (voir `compact_classes/LISEZMOI.md`).

### Migrer depuis Signature / CompactClasses

1. Dans `dependencies`, remplacer `Ethinil-Signature` et `Ethinil-CompactClasses` par `Ethinil-BrotatoTweakSuite` (une seule fois).
2. Dans `signature_palette.tres`, remplacer le chemin du script `res://mods-unpacked/Ethinil-Signature/ethsig_palette.gd` par `res://mods-unpacked/Ethinil-BrotatoTweakSuite/signature/ethsig_palette.gd`.

Rien d'autre : balises, préfixes et méta sont les mêmes.
