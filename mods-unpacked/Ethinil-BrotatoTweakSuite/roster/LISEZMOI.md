# Module Roster (`roster/`, préfixe `ethro_`)

Sur l'écran de choix du perso, aide à n'afficher que les persos qu'on veut jouer. N'ajoute aucun contenu.

## Ce que ça fait

- **Bouton « Brotato Vanilla »** en premier dans la barre des extensions (touche X), suivi d'un trait. Il regroupe tous les persos du jeu de base. Décoché, ces persos sont grisés (ou cachés, voir la case). Il ne change rien à la boutique.
- **Case « Cacher grisés »** dans le panneau d'options en haut à droite, sous « Coop ».
  - Décochée : comportement du jeu, les persos désactivés sont **grisés**.
  - Cochée : ils sont **cachés** (ni dans la grille, ni dans le « ? » au hasard). Un perso est alors désactivé si l'extension dont il a besoin (`required_item_set`) **ou** l'extension qui le contient est décochée.
  - Le réglage est gardé dans `user://ethinil_bts.cfg` (section `roster`). Valeur de départ : `MASQUER_PAR_DEFAUT` dans `ethro_roster.gd`.

## Fichiers

| Fichier | Rôle |
|---|---|
| `ethro_roster.gd` | Outils communs : la fausse extension Vanilla, le réglage « masquer », « à quelle extension appartient ce perso ? » |
| `vanilla/ethro_vanilla_update.tres` | La fausse extension Vanilla (une `UpdateData` du jeu, réglable dans l'Inspecteur) : id `ethro_vanilla`, couleur crème, icône, logo, bannière |
| `vanilla/*.png` | Icône 128 × 128 (blanche, teintée par la couleur), logo 1020 × 300, bannière 600 × 202 |
| `extensions/item_set_bar.gd` | Ajoute le bouton Vanilla à la barre X |
| `extensions/character_selection.gd` | La case, la règle de désactivation, la grille sans les persos cachés |
| `translations/ethro.csv` | Textes (EN / FR) |

## Pour les moddeurs

Rien à faire : un perso rangé dans le `item_set.characters` de votre extension (`UpdateData` ajoutée à `ItemService.update_data_list`) suit automatiquement votre extension. Un perso de mod qui n'est dans aucune extension (même s'il est rangé dans la liste du jeu de base) ne suit aucune extension : ni Vanilla ni une autre ne le cache. Vanilla = seulement les persos d'origine du jeu (fiche hors de `res://mods-unpacked/`).

La fausse extension Vanilla n'est **pas** dans `ItemService.update_data_list` (sinon les objets du jeu de base seraient comptés deux fois dans la boutique). Son état coché / décoché est rangé par le jeu comme celui des vraies extensions (`ProgressData.deactivated_update_data`).
