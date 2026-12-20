# Berserker (Ethinil)

Un personnage de mêlée qui entre en rage en tuant des ennemis, puis s'épuise.
Et une quête épique, **Hache-démon** : la Faucheuse d'âmes, une hache maudite
qui se nourrit d'âmes, évolue sur 5 stades et se paie en PV Max.

Préfixe : `ethbk_`. Dépend de **Ethinil-Transformations** (rage et fatigue),
**Ethinil-BrotatoTweakSuite** (couleurs des textes, panneau des classes),
**Ethinil-Quests** (la quête) et **Ethinil-Interlude** (intro de la quête et
filtre rouge), et des DLC Abyssal Terrors et Primal Dread. Jouable en coop.

Le perso et la quête sont **séparés** : le Berserker peut jouer normalement
(armes de mêlée), et la quête peut être prise par la plupart des persos. Tout
ce qui touche à la hache (évolution, morsure, jauge des âmes, filtre) vaut pour
**tout porteur** de la hache.

Conception complète et valeurs d'équilibrage : doc projet `claude/berserker.md`.

## Le personnage — `content/characters/berserker/`

| Quoi | Où |
|---|---|
| Fiche du perso (effets, armes de départ, apparence) | `berserker_data.tres` |
| +5 % Vitesse, +5 % Critique | `ethbk_vitesse.tres`, `ethbk_critique.tres` |
| Armure figée à 0, −1 par vague, les objets ne comptent pas | `ethbk_armure_figee.tres` (script `content/ethbk_effet_stat_figee.gd`) |
| Gains de PV Max augmentés à chaque vague | `ethbk_gain_pv_par_vague.tres` (`content/ethbk_effet_gain_par_vague.gd`) |
| +1 Régénération par vague | `ethbk_regen_par_vague.tres` (`content/ethbk_effet_stat_par_vague.gd`) |
| Toutes les armes sont aussi des Lames | `ethbk_classe_lame.tres` (`content/ethbk_effet_classe_ajoutee.gd`, affiché par `extensions/synergy_container.gd`) |
| Pas de Fléau, de Fouet, ni d'armes « à frappe animée » | `ethbk_bannir.tres` (`banned_behaviors`, mod Transformations) + texte `ethbk_armes_animees.tres` |
| Départ avec Folie et Cicatrice | `ethbk_depart_insanity.tres`, `ethbk_depart_scar.tres` |
| Citation | `ethbk_citation.tres` |

### Rage et fatigue — `transformation/`
Deux paliers du mod Transformations, enchaînés : forme normale → **Rage** →
**Fatigue** → forme normale.
- `berserker_rage_jauge.tres` : jauge de kills (40 à 120 selon le critique) ;
  un ennemi compte selon sa valeur (max 3), une élite pour 10.
- `berserker_palier_rage.tres` / `berserker_palier_fatigue.tres` : stats et
  durées (`berserker_rage_duree.tres`, `berserker_fatigue_duree.tres`).
- Le **tourbillon** : en rage, toutes les armes de mêlée du Berserker tournoient
  autour de lui (`extensions/melee_weapon.gd`, `content/rage/`).
- Ambiance : matériaux, arbres, fruits et caisses rouge sang
  (`extensions/gold.gd`, `neutral.gd`, `consumable.gd`, `content/zone/`) ; en
  coop, une part selon le nombre de Berserker.

## La quête Hache-démon — `content/quete_hache/`

| Quoi | Où |
|---|---|
| Fiche de la quête (épique, persos exclus, conditions) | `ethbk_quete_hache_data.tres` |
| Intro avant la vague 1 (mod Interlude) | `content/intro/ethbk_intro.tres` |
| Filtre rouge selon le stade, retiré au stade 5 | `content/filtres/ethbk_filtre_stade_1..4.tres`, posé par `extensions/main.gd` |
| La hache (5 stades : fiches, stats, scènes, images) | `content/weapons/soulreaver/` |
| Âmes, évolution, morsure, dette de sang | `content/ethbk_evolution.gd` (seuils et prix en haut du fichier) |
| Fenêtre et bouton d'évolution (solo et coop) | `content/ui/`, `extensions/shop.gd`, `coop_shop.gd`, `coop_item_popup.gd` |
| Cinématique d'évolution | `content/evolution/` |
| Animation de la morsure de fin de vague | `content/morsure/` |
| Jauge des âmes | `content/characters/berserker/jauge_ames/` + `transformation/berserker_jauge_ames.tres` |
| Ennemis dévorés par la hache | `content/devoration/` |
| Prêt caché qui annule le malus Légendaire | `soulreaver/N/ethbk_soulreaver_N_pret.tres` + `extensions/run_data.gd` |

## Objet

**Médaillon maudit** (`content/items/medaillon_maudit/`) : l'inverse de la
Médaille, pour toutes les patates.

## Textes

`translations/bk.csv` (EN / FR). Godot recrée les `.translation` à
l'ouverture de l'éditeur. Les couleurs viennent du module Signature de Brotato
Tweak Suite (`signature_palette.tres`).
