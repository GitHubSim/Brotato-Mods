# Berserker (Ethinil) — en cours de construction

Entre en rage en tuant des ennemis, puis s'épuise. Ne vit que par sa hache démoniaque, le Soulreaver.

Dépend de **Ethinil-Transformations** et **Ethinil-CompactClasses**. Préfixe : `ethbk_`.

## Fichiers de base
- `mod_main.gd` : ajoute le perso avec les patates du jeu et le déverrouille (même méthode que la Magical Girl et le Loup-garou).
- `content/characters/berserker/berserker_data.tres` : la fiche (Soulreaver stade 1 au départ, effet Rage).
- `extensions/weapon_selection.gd` : ses armes de départ sont toujours choisissables, même verrouillées dans la sauvegarde.
- `content/characters/berserker/berserker_icon.png` : icône **provisoire** (la patate du jeu avec une aura).
- `translations/bk.csv` : le nom du perso, le texte de la Rage et le nom de la hache (EN / FR).

## Rage (lot 1, 25/11) — `content/characters/berserker/transformation/`
Cycle : forme humaine → **Rage** → **Fatigue** → forme humaine… (2 paliers de Transformations qu'on quitte).
- `berserker_effect_transformation.tres` : l'effet posé sur la fiche (paliers Rage + Fatigue, indicateur).
- `berserker_palier_rage.tres` : Trigger = `berserker_rage_jauge.tres` (jauge de kills, 30 kills pour tester, redescend de 5 %/s après 2 s sans kill) ; Return Trigger = `berserker_rage_duree.tres` (jauge de kills en Drain : se vide en 8 s, +5 % par kill) ; Then Tier = 2 ; effets : `berserker_rage_stats.tres` (+30 % dégâts, +30 % vitesse d'attaque, valeurs de test).
- `berserker_palier_fatigue.tres` : Return Trigger = `berserker_fatigue_duree.tres` (5 s) ; Then Tier = 0 ; effets : `berserker_fatigue_stats.tres` (−20 % vitesse, −20 % vitesse d'attaque, −10 % esquive, −3 armure, valeurs de test).
- `berserker_indicateur.tres` : un rond qui se remplit (image placeholder de Transformations), rouge en rage, gris en fatigue, qui se vide pendant ces deux paliers.

## Le Soulreaver (25/11) — `content/weapons/soulreaver/`
Hache à 5 stades, jamais en boutique (« Can Be Looted » décoché), rangée avec les armes du jeu par `mod_main.gd`.
- Images : `ethbk_soulreaver_1.png` → `_5.png` (en jeu) et `…_icon.png` (icônes 96×96).
- Scènes : `ethbk_soulreaver_1.tscn` → `_5.tscn` (copiées de la hachette du jeu : attaque en **balayage**). Le nœud Sprite a un **Offset** qui place le milieu des deux mains sur la poignée ; la zone de coups (Sprite/Hitbox/Collision) couvre de la poignée au bout des lames.
- Fiches : `N/ethbk_soulreaver_N_data.tres` (nom, icône, 11 classes, tier) et `N/ethbk_soulreaver_N_stats.tres` (dégâts, vitesse, portée : **valeurs de test**).
- **Traînée de sang** (stades 2 à 5) : nœud `TraineeSang` de chaque scène, script `ethbk_trainee_sang.gd`. Les rubans suivent les positions passées du tranchant pendant que la hache frappe. Réglages : **Bands** (une `ethbk_bande_trainee.gd` par bande : Center, Half Width, Life, Wave…), **Lifetime**, **Blade Start / Blade End** (bouts du tranchant depuis le centre de l'image), **Colors** (dégradé selon l'âge), **Edge …** (liseré), **Drop …** (gouttes). T2 : 1 petite bande ; T3 : 2 petites ; T4 : 2 petites + la moyenne ; T5 : les 4.

## À faire
Perte de contrôle, tourbillon, insensibilité à la douleur, Soulreaver (âmes, effets par stade, malédiction), évolution dans la boutique, prêt et part de l'Insatiable, stats de base, apparence. Conception complète : `claude/berserker.md` (projet claude.ai).
