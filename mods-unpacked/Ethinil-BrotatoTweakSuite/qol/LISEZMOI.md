# Module QOL (`qol/`, préfixe `ethqol_`)

Petits conforts de jeu qui changent un comportement du jeu de base. N'ajoute aucun contenu.

## B / Échap = Retour sur le choix du perso

- **Jeu de base** : sur l'écran de choix du perso, B ne revient au menu qu'en solo. En coop, il ne fait rien : il faut aller sur « Retour » en haut à gauche.
- **Avec BTS** : B revient au menu aussi en coop. Si le joueur a déjà choisi son perso (« prêt »), son premier B retire seulement ce choix (comme dans le jeu) ; un deuxième B revient au menu.
- B fait exactement comme le bouton Retour : remise de la zone « au hasard » si c'est le réglage, puis sauvegarde.
- Fichier : `extensions/character_selection.gd` (fonctions surchargées : `_can_go_back_with_ui_cancel`, `_on_BackButton_pressed`, `_go_back`).
- Compatible avec Ethinil-Quests, qui étend le même écran (seulement `_change_scene`).

## La grille ne fait plus le tour vers le bas

- **Jeu de base** : sur l'écran de choix du perso, « bas » sur la dernière ligne de la grille renvoie tout en haut. Pénible quand on vise les persos d'une extension rangée en bas.
- **Avec BTS** : « bas » sur la dernière ligne ne fait plus rien. Le haut ne change pas.
- Comment : `set_neighbour_bottom = false` sur chaque grille de l'écran (`_get_inventories()`), dans `_ready()` du même fichier `extensions/character_selection.gd`. C'est `inventory.gd` (`__set_focus_neighbours`) qui posait ce voisin « qui fait le tour ».

## Écran d'accueil : B va sur « Quitter »

- **Jeu de base** : B ne fait rien sur l'écran d'accueil ; pour quitter, il faut descendre ou monter jusqu'au bouton.
- **Avec BTS** : B met le curseur sur « Quitter » (sans quitter : A pour confirmer).
- Pas quand un autre écran est affiché (Options, Codex…), ni quand une fenêtre est ouverte par-dessus, ni pendant l'image où l'on revient sur l'accueil (le B qui ferme Options ne saute pas aussi sur Quitter). Rien sur consoles (bouton caché).
- Fichier : `extensions/main_menu.gd` (`_input`, `visibility_changed`).
