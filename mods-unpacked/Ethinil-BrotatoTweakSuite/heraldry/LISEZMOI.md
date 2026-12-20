# Module Heraldry (`heraldry/`, préfixe `ethhd_`)

Sur l'écran de choix du perso, chaque case montre **la couleur de son extension**. N'ajoute aucun contenu.

- Couleur = le champ `color` de l'`UpdateData` de l'extension qui contient le perso : Abyssal Terrors bleu, Primal Dread vert, New Dawn jaune, Paws n' Claws rose, Voyage au Centre de la Terre orange… Persos d'origine du jeu : crème (fausse extension Vanilla du module Roster).
- **Perso pas gagné en cauchemar** : un cadre simple de cette couleur.
- **Perso gagné en cauchemar** : le cadre cauchemar du jeu (cuivré) prend cette couleur. On garde donc les deux informations : cadre simple = pas encore, cadre orné = cauchemar gagné.
- Persos de mods sans extension : rien ne change.
- Le fond de la case (Danger max battu) ne change pas.

## Régler le dessin

- `ethhd_cadre.tres` (`StyleBoxFlat`, Inspecteur) : le cadre simple. Le code ne change que **Border Color** (il garde l'alpha réglé). **Border Width** = épaisseur (3 px), **Corner Radius** = arrondi (8 px), **Expand Margin** = débord hors de la case, **Shadow** = halo. Laisser **Draw Center** décoché.
- `ethhd_cadre_cauchemar.png` : copie en gris de `res://ui/hud/frames_character/frame_character_1.png` (le cadre cauchemar du jeu, 86 × 86). Teinter multiplie les couleurs (cuivre × bleu = marron sale), donc on part d'une image grise : le clair devient la couleur de l'extension, le noir reste noir. Le code copie le style du jeu et y met cette image + **Modulate Color** = couleur de l'extension.

## Pour les moddeurs

Rien à faire : donnez une `color` à l'`UpdateData` de votre extension et rangez vos persos dans son `item_set.characters`.

## Fichiers

| Fichier | Rôle |
|---|---|
| `ethhd_cadre.tres` | Cadre simple (réglable dans l'Inspecteur) |
| `ethhd_cadre_cauchemar.png` | Cadre cauchemar du jeu, en gris, à teinter |
| `extensions/character_selection.gd` | Après `_refresh_item_set_requirements()` du jeu : teinte le cadre cauchemar ou pose le cadre simple |

Utilise `roster/ethro_roster.gd` (`extension_du_perso`).
