# Le Pilote et la quête 8R0-DR1LL (Voyage au Centre de la Terre)

> 8R0-DR1LL vient de l'ancien mod séparé « Ethinil-Mecha », intégré à
> Ethinil-VoyageAuCentreDeLaTerre le 12/12/2026. Ses fichiers gardent le préfixe
> `ethmc_`. Extensions de script : `extensions/mecha/` ; le reste : `content/`.
> Le code de chargement est dans le `mod_main.gd` de VACDLT (`_ethmc_preparer`).
>
> **Depuis le 15-17/12/2026, 8R0-DR1LL n'est plus un personnage mais une quête.**
> Le perso s'appelle le **Pilote** et se bat avec des drones. La section
> « État actuel » ci-dessous fait foi ; les sections « Lot… » plus bas sont
> l'historique (le perso 8R0-DR1LL y monte encore dans son mecha).

Dépend, comme tout VACDLT, de **Ethinil-BrotatoTweakSuite** (module Signature :
couleur `mecha` dans les descriptions ; module Compact Classes : classes des
armes du mecha) et de **Ethinil-Quests** (les quêtes 8R0-DR1LL et Chasseur de
ferraille). Exige les 2 DLC (« méca uniquement » vient de Primal Dread).

## État actuel (18/12/2026)

### Le Pilote (le personnage)

| Quoi | Où |
|---|---|
| Fiche du perso (`my_id` `character_ethmc_8r0_drill` gardé pour les sauvegardes, nom `CHARACTER_ETHMC_PILOTE`) | `content/characters/8r0_drill/ethmc_8r0_drill_data.tres` |
| Ses stats (pas de mêlée, +3 % dégâts par arme, +25 Portée, +15 % gains d'Ingénierie, −3 Armure, −10 % Vitesse, −25 % gains de PV, −50 % gains de Dégâts à distance) | `content/characters/8r0_drill/pilote/` |
| Son arme : le **Drone** (4 rangs), des drones laser qui flottent autour de lui, une couleur de rayon par rang, ciblage normal du jeu | `content/weapons/drone_sparky/` |
| Armes de départ : le Drone + les armes à distance de base du jeu | fiche du perso (`starting_weapons`) |
| Défi « gagner une partie avec le Pilote » : débloque le Drone pour tous | `content/characters/8r0_drill/ethmc_chal_pilote.tres` + `_ethmc_defi_pilote()` dans `mod_main.gd` |
| Tant que le défi n'est pas réussi, le Drone apparaît quand même dans la boutique du Pilote | `extensions/mecha/item_service.gd` (`update_pools`) |

### La quête épique 8R0-DR1LL (le mecha)

| Quoi | Où |
|---|---|
| Fiche de la quête (`epic = true`, quête favorite du Pilote, arme à distance obligatoire) | `content/quete_mecha/ethmc_quete_mecha_data.tres` |
| Persos exclus : Variant, Marchand d'armes, Pacifiste, Pyromane, Artificier (pas de pièces mécas possibles) et Droïde (trop facile) | même fiche, `excluded_characters` |
| Départ : Sparky le flingue imposé, pas d'armes en boutique, kit de 3 pièces mécas | conditions de la quête |
| Tout le mecha (pièces, Installer, MK-Gun, tas, cinématique) se déclenche si le joueur **possède l'objet de quête** | `ETHMC_PIECES.a_le_mecha(p)` dans `content/characters/8r0_drill/ethmc_pieces.gd` |
| Boutique solo : « Installer » prend la case de « Bannir » | `extensions/mecha/shop_item.gd` |
| Objectif accompli quand le dernier MK est assemblé (après la cinématique) | `ethmc_verifier_quete` dans `shop.gd` / `coop_shop.gd` |
| Roi, Renégat, Curieux : les objets installés ne comptent pas | `extensions/mecha/run_data.gd` |

### Sparky, les MK et les drones

Un seul script de rayon pour tous : `content/weapons/flingue_laser/ethmc_sparky.gd`.
Sur le nœud racine de chaque scène : `decharge_active` (explosion à court de
munitions, seulement les MK), `alarme_active` (bip de surchauffe), couleurs du
rayon (`couleur_rayon`, `couleur_halo`, `couleur_coeur`).

### La quête Chasseur de ferraille

`content/quete_droides/` : tuer des ennemis mécas rapporte des pièces mécas.
Elle n'a plus de perso propriétaire.

# Historique

## Lot 1 (07/12/2026) : le pilote à pied (« MK0 »)

| Quoi | Où |
|---|---|
| Fiche du perso | `content/characters/8r0_drill/ethmc_8r0_drill_data.tres` |
| Casque et visage (calques 150 × 150 posés sur la patate) | `ethmc_casque.png` (profondeur 700, au-dessus) et `ethmc_visage.png` (500) |
| Icône de sélection (96 × 96) : le pilote seul | `ethmc_icon.png` (image du pilote du 01/12, détourée) |
| Grande image du panneau de sélection (le pilote devant l'épave) | `ethmc_portrait.png` + `extensions/mecha/character_panel_ui.gd` (cache la patate dessinée en direct, garde le sol et le cadre) |
| Effet « Pas d'armes à la boutique » | celui du Survivant, réutilisé tel quel (`res://items/characters/survivor/survivor_effect_no_weapon_in_shop.tres`) |
| Effet « méca uniquement » | celui du Droïde, réutilisé tel quel (`res://items/characters/droid/droid_effect_meca_only.tres`) |
| Ligne de texte « Tas de rouille » | `ethmc_texte_epave.tres` : effet du jeu avec `key` vide, il n'affiche que son texte |
| Sparky (le flingue laser) | `content/weapons/flingue_laser/` : scène copiée du Pistolet (même taille, contour blanc) avec le script `ethmc_sparky.gd` (dessin du rayon) ; dégâts par `ethmc_rayon.tscn` / `.gd` |
| Textes | `translations/ethmc.csv` (Godot crée les `.translation` à l'ouverture de l'éditeur) |
| Arme toujours choisissable au départ | `extensions/mecha/weapon_selection.gd` |

### Sparky : un rayon continu (valeurs de départ, à équilibrer)

Inspiré des lasers des plantes mécas de Primal Dread et de la Foreuse.

- **Comment ça marche** : l'arme tire 5 fois par seconde (recharge 12) un vrai projectile du jeu, invisible (`ethmc_rayon.tscn` = la balle du Pistolet Laser, sprite caché). Il apparaît directement sur la cible verrouillée (un ennemi qui passe devant ne l'arrête pas) et la touche seule (mono-cible) ; Perforation et Rebond repartent de la cible ; comme c'est un vrai projectile, Perforation, Rebond, Balle Tranchante, Cache-Oeil… marchent. `ethmc_sparky.gd` dessine la tige (Line2D, texture du laser ennemi teintée orange) : du canon, puis par chaque ennemi que le dernier projectile a vraiment touché (signal `hit_something`). Le jeu tourne déjà l'arme vers la cible la plus proche : la tige suit la cible et passe à la suivante quand elle meurt.
- **Dégâts** : 1 par touche (≈ 5 par seconde), une seule cible sans objet de Perforation / Rebond. Bonus : 20 % des Dégâts à distance + 20 % de l'Ingénierie, **par touche** (×5 par seconde).
- **Surchauffe** : recharge longue du jeu (comme le Chain Gun) : tous les 25 tirs (≈ 5 s de rayon), pause de 12 × la recharge (≈ 2,4 s). Pendant la pause, le bout du canon rougeoie (`ethmc_surchauffe.png`, en mode additif) et s'éteint peu à peu.
- **Cible** : la plus proche du **centre du joueur** (le jeu mesure depuis l'arme), puis verrouillée tant qu'elle est vivante et à portée (réécriture de `get_direction_and_calculate_target()`).
- **Faisceau** : 3 `Line2D` (halo additif, corps texturé, cœur additif), lueur + étincelles à l'impact. Le bout **glisse** d'une cible à l'autre (`vitesse_glissement`), le rayon jaillit du canon et s'éteint en fondu (`vitesse_fondu`). Taille par stade : `ECHELLE_RAYON` dans `ethmc_stades.gd` (1 / 1,5 / 2 / 2,6 / 3,3).
- **Sens du mecha** : il se tourne vers la cible de Sparky (canon du bon côté), sinon vers où il marche.
- **Surchauffe visible** : halo rouge + cœur clair (additifs) au bout du canon, fumée (`CPUParticles2D`, `ethmc_fumee.png`), flingue qui vire au rouge à pied. Réglages dans l'Inspecteur (`Taille Chaleur`, `Pulsation Chaleur`, `Couleur Flingue Chaud`, `Fumee Par Seconde`).
- **Côté Foreuse** : 15 % de critique ×2,5 ; 25 % de chance de gagner 1 matériau en tuant d'un coup critique (effet de la Foreuse, valeur réduite) ; +5 % Vitesse d'attaque toutes les 10 s jusqu'à la fin de la vague (Foreuse : +10 % / 5 s). Ensembles : Outil + Précis.
- Jamais en boutique (`can_be_looted = false`), un seul rang pour l'instant. Les noms de fichiers gardent « flingue_laser » (créés avant le nom Sparky) ; les identifiants sont `weapon_ethmc_sparky`.

## Lot 2 (07/12/2026) : les stades MK1 à MK4

| Quoi | Où |
|---|---|
| % de réparation, seuils, stats | `content/characters/8r0_drill/ethmc_stades.gd` (constantes en haut du fichier) |
| Habillage du joueur en combat | `content/characters/8r0_drill/ethmc_mecha_noeud.gd`, posé sur le joueur par `extensions/mecha/player.gd` |
| Dessins des stades, déjà à la taille du jeu | `content/characters/8r0_drill/stades/ethmc_mk1…4_corps.png` (100 / 130 / 150 / 175 px de haut) et `ethmc_mk1…4_canon.png` (canon à part, qui tourne). Les anciens `ethmc_mk1…4.png` (canon dessiné sur le corps) ne servent plus. |
| Sparky caché et accroché au canon en mecha | `ethmc_mode_mecha()` dans `ethmc_sparky.gd` |

- **% de réparation** : rangé dans les effets du joueur (clé `ethmc_reparation`), donc sauvegardé avec la partie. Seuils : 10 / 30 / 60 / 100 % pour MK1 à MK4.
- **Stats** : Armure 0 / 3 / 6 / 9 / 12 ; chaque point d'Armure donne aussi −2 % Vitesse, +2 PV max, −2 % Esquive (MK4 : +12 Armure, −24 % Vitesse, +24 PV, −24 % Esquive). Le stade déjà appliqué est retenu (`ethmc_stade_applique`) : seule la différence est ajoutée ou retirée.
- **En mecha** : texture de la patate, pieds et apparences des objets cachés ; dessin du MK posé à côté du sprite de la patate : il recopie 30 % de ses rebonds (`AMORTI`), son sens gauche/droite, sa couleur et son matériau (flash quand on est touché) ; ombre et Hurtbox agrandies (copie de la forme : elle est partagée entre joueurs en coop) ; Sparky invisible (`sprite.visible`, car le jeu remet `self_modulate` à 1 à chaque coup critique), posé au bout du canon dessiné, le rayon et la lueur de surchauffe partent de là.
- **Canon qui tourne** : enfant du corps, posé sur son `attache`, il pivote autour de son pied (`pivot`) pour que le tube pointe vers la cible ; Sparky (invisible) est placé sur sa `bouche`. Vitesse et limites : `VITESSE_CANON`, `CANON_MIN` / `CANON_MAX`, `CANON_REPOS` dans `ethmc_stades.gd`. MK1 et MK2 ont le même canon.

## Lot 3 (07/12/2026) : le bouton « Installer (pièce) » (solo)

| Quoi | Où |
|---|---|
| Table objet → pièce, 8 points par pièce (objet I = 1, II = 2, III = 3, IV = 4), surcoût progressif (+10 / 20 / 30 / 40 % selon le stade, `SURCOUTS`), installation | `content/characters/8r0_drill/ethmc_pieces.gd` |
| Le bouton sur les cartes de la boutique | `extensions/mecha/shop_item.gd` |

- Le bouton est une copie du bouton « Démonter » du jeu, sans ses connexions, placé juste après lui. Il n'apparaît que pour 8R0-DR1LL, pour un objet de la table dont la pièce n'est pas encore réparée.
- Installer (07/12, après test : l'effet différé était trop punitif) : on paie le prix d'achat + un surcoût progressif selon le stade actuel (+10 % vers le MK1, +20 % vers le MK2, +30 % vers le MK3, +40 % vers le MK4, depuis le 08/12), l'objet va dans l'inventaire avec son effet tout de suite, ET son identifiant est noté dans sa pièce (effets du joueur, clé `ethmc_installes`, sauvegardés). Acheter normalement ne répare rien.
- % de réparation = points / 48 → stade MK (5 → MK1, 15 → MK2, 29 → MK3, 48 → MK4).
- Caisses (`extensions/mecha/upgrades_ui_player_container.gd`) : bouton « Installer » sous « Prendre » ; l'objet est gratuit, on paie seulement le surcoût (le même % qu'en boutique, selon le stade) pour qu'il répare aussi sa pièce.
- Icône de la pièce sur le bouton d'achat et sur « Prendre » des caisses (`extensions/mecha/item_service.gd`, même place que l'icône de la Fée ou du Curieux).
- Pas encore : coop (cartes compactes), jokers (pièces mécas), boutique qui favorise les pièces incomplètes, affichage des pièces (lot 4). La table d'objets attend la vérification d'Ethinil.

## Les armes : Sparky (pilote), puis le MK-Gun : Bore Beam MK1 → Core Cutter MK2 → Matter Melter MK3 → Doom Drill MK4

Sparky (rang I) ne sert qu'au pilote à pied. À chaque stade, l'arme est échangée automatiquement (`changer_arme()` dans `ethmc_stades.gd`, appelée au changement de stade, en boutique comme en combat) :

| Stade | Arme | Rang | Dégâts / touche | Bonus Distance + Ingénierie | Critique | Portée | Matériau sur kill critique |
|---|---|---|---|---|---|---|---|
| Pilote | Sparky | I | 8 | 20 % + 20 % | 15 % | 400 | 25 % |
| MK1 | Bore Beam MK1 | I | 9 (délai 7) | 30 % + 30 % | 15 % | 400 | 25 % |
| MK2 | Core Cutter MK2 | II | 12 (délai 6) | 40 % + 40 % | 18 % | 425 | 40 % |
| MK3 | Matter Melter MK3 | III | 16 (délai 5) | 50 % + 50 % | 21 % | 450 | 60 % |
| MK4 | Doom Drill MK4 | IV | 22 (délai 4) | 60 % + 60 % | 25 % | 500 | 100 % |

Même scène et même script que Sparky (rayon, cible verrouillée, surchauffe), invisibles en mecha ; icônes = le canon de chaque MK. Fichiers : `content/weapons/laser_mecha/`. `weapon_id` commun `weapon_ethmc_laser`, jamais en boutique.

## Lot 4.1 (08/12/2026) : la fenêtre du mecha (solo)

- **Bouton « 8R0-DR1LL »** dans la zone des armes, à droite de l'arme : petite jauge vivante (épave qui devient neuve) et % de réparation. Fichiers : `extensions/mecha/shop.gd`, `content/ui/ethmc_bouton_mecha.gd`.
- **Fenêtre du mecha** au clic (`content/ui/ethmc_fenetre_mecha.tscn` + `.gd`) : médaillon du stade (pilote, MK1… MK4), % et barre segmentée avec les seuils MK1-MK4 (`ethmc_barre.gd`), prochain stade ; au centre la jauge (shader `ethmc_jauge.shader`, celui de test_jauge) ; 6 anneaux de 8 segments (`ethmc_anneau.gd`) reliés à leur pièce par des traits (`ethmc_traits.gd`). Survol / manette sur un anneau : fiche de la pièce (points, objets installés). Fermer, B ou Échap ferment.
- Réglages faciles : positions des anneaux et des points des pièces en haut de `ethmc_fenetre_mecha.gd` (`CADRE_MECHA`, `Y_ANNEAUX`, `POINTS_PIECES`) ; polices et couleurs dans la scène (Inspecteur).
- Sparky : `cooldown` 12 → 8, surchauffe toutes les 40 tirs (au lieu de 25), 3 dégâts par touche (au lieu de 1).
- Sparky et la MK-Gun : ni recyclables, ni combinables, ni mécanisables (`extensions/mecha/item_popup.gd`, `extensions/mecha/item_service.gd`).

## Réglages du 11/12/2026

- Toutes les armes (Sparky et MK-Gun) : `cooldown` 8, surchauffe toutes les 40 tirs (les MK-Gun étaient restées à 12 / 25 : le MK1 tirait moins que Sparky). Dégâts 5 / 9 / 14 / 22 / 35.
- Vitesse : −4 % par point d'armure (test, au lieu de −2 %).
- Rayon : vise le centre du corps (la Hurtbox), s'arrête un peu avant ; pas de dégâts tant qu'il n'est pas arrivé sur sa nouvelle cible ; glisse plus vite (30).
- Barre de vie remontée avec le MK (`LifeBarTransform`).
- Pas lourds du mecha (`PAS_HAUTEUR`, `PAS_PAR_SECONDE`, `PAS_INCLINAISON` dans `ethmc_stades.gd`) à la place du rebond de la patate (`AMORTI = 0`).

## Les 6 tas de ferraille (11/12/2026)

- Dans l'inventaire, un objet **installé** quitte la liste normale et va dans le **tas** de sa pièce : on ne confond plus un objet acheté et un objet installé. Seul l'affichage change : pour le jeu, l'objet est toujours dans l'inventaire et son effet marche.
- 6 faux objets (`ItemData` créés en code, jamais donnés au joueur) juste après le perso : dessin du tas (`content/characters/8r0_drill/tas/`), nom de la pièce, cadre gris → bleu (3 pts) → violet (6) → rouge (réparée). Fiche au survol : points et objets installés (`ethmc_effet_tas.gd`, qui remplace `get_text`).
- Fichiers : `ethmc_tas.gd` (création des tas, liste à afficher), `extensions/mecha/player_gear_container.gd` (`set_items_data`), `extensions/mecha/end_run.gd` (écran de fin, solo), `extensions/mecha/shop.gd` (clic sur un tas = fenêtre du mecha).
- Après test (11/12, 12 h 25) : +5 PV max et −3 % de vitesse par point d'armure ; le mecha disparaît en fondu à la mort ; le rayon se pose directement sur sa cible à l'allumage et finit son trajet jusqu'à l'endroit où elle meurt.

## Lot 4.2 (11/12/2026) : jokers et dégâts élémentaires

- **Jokers** (« Rafistoler » à l'écran) dans la fenêtre du mecha : on choisit une pièce (survol, clic ou manette sur son anneau), puis le bouton lui donne +1 point contre des pièces mécas. Prix selon le stade actuel : 1 en pilote, 2 en MK1, 3 en MK2, 4 en MK3 (`COUTS_JOKER`). Nombre utilisé : clé `ethmc_jokers`.
- **Au MK4** (mecha fini), « Améliorer méca » du jeu est autorisé sur le Doom Drill MK4 (avant, interdit : l'arme change à chaque stade). Les pièces mécas servent alors à l'améliorer (`extensions/mecha/item_service.gd`). Le joker est noté dans la pièce (« Pièce méca (joker) ») et apparaît dans la fiche et dans le tas. À la fermeture, la boutique se rafraîchit (tas, arme, stats, boutons Installer).
- Toutes les armes gagnent aussi en puissance avec les **Dégâts Élémentaires** : Distance / Ingénierie / Élémentaire à 20 % (Sparky), 25 % (MK1), 33 % (MK2), 40 % (MK3), 50 % (MK4) chacun.

## Rebonds (11/12/2026, contre les hordes)

- Le rayon (un vrai projectile) rebondit vers un ennemi proche : MK1 1 rebond (-50 % de dégâts), MK2 1 (-40 %), MK3 2 (-30 %), MK4 3 (-20 %). Sparky : 0. Réglages `bounce` et `bounce_dmg_reduction` des `_stats.tres`. Le dessin du rayon suit les ennemis touchés en plus.
- Caisses : le bouton Installer est une copie de « Recycler » (affichage `RecycleValueDisplay`) : « Installer (Cockpit +1)  -3 » + icône des matériaux.

## Après test du 11/12/2026 (14 h)

- **Bonus de pièce finie** (une seule fois, `BONUS_PIECE` dans `ethmc_pieces.gd`) : Blindage +3 Armure, Cockpit +5 % Chance Critique, Canon +10 % Dégâts, Jambes +5 % Vitesse, Bras +10 % Vitesse d'Attaque, Réacteur +3 Régénération de PV. Affiché dans la fiche de l'anneau et du tas ; pastille verte avec un « V » sur l'anneau.
- **Démonter** en boutique les objets de la liste dont la pièce est déjà réparée : prix de démontage du jeu, +1 pièce méca (`extensions/mecha/shop_item.gd`).
- Rafistoler : on choisit la pièce par clic / A sur l'anneau (plus au simple passage) ; pièce la moins avancée choisie d'office ; bouton « Rafistoler [icône pièce] 1 [icône pièce méca] ».
- Le mecha regarde là où il marche ; seul le canon vise.
- Bouton du mecha en boutique : fond bleu (MK2), violet (MK3), rouge (MK4).
- Jeton (`item_gambling_token`) ajouté au Cockpit ; Feu de Camp au Réacteur ; Hameçon retiré.
- Seuils des stades : 15 / 35 / 65 / 100 % (au lieu de 10 / 30 / 60 / 100).
- Sparky : 8 dégâts, bonus Distance / Ingénierie / Élémentaire à 25 % ; kit de départ : 3 pièces mécas au début de la 1re vague (`KIT_PIECES_MECAS`).
- Perforation 1 de base sur toutes les armes (Sparky et MK-Gun), -50 % de dégâts sur l'ennemi traversé.
- Canon à 360° : au-delà de 100° vers l'arrière, son dessin est retourné verticalement (`scale.y = -1`).
- MK-Gun « beaucoup de petits dégâts » : délai 7 / 6 / 5 / 4 images, dégâts 9 / 12 / 16 / 22, surchauffe tous les 50 / 60 / 70 / 80 tirs.

## Hordes (11/12/2026, 16 h 30)

- Rebonds 1 / 2 / 3 / 4 et perforation 1 / 1 / 2 / 2 du MK1 au MK4 (Sparky : 0 rebond, 1 perforation).
- **Décharge de surchauffe** (`ethmc_sparky.gd`, réglages dans l'Inspecteur : `decharge_active`, `decharge_degats` = 5 × une touche, `decharge_taille`) : au début de chaque surchauffe, une explosion du jeu (celle des Mines) part du joueur, plus grosse avec les MK.

## Survie (11/12/2026, 16 h)

- +10 PV max à chaque MK (`PV_PAR_STADE`), en plus des +5 PV par point d'armure ; esquive −1 % par point d'armure (au lieu de −2 %).

## Assemblage et cinématique (11/12/2026, version 1)

- Atteindre un seuil ne change plus le MK tout seul : le MK est **prêt**, il faut l'**assembler** dans la fenêtre du mecha (bouton « Assembler le MK2 »). 2e condition : assez d'**Ingénierie** (5 / 10 / 15 / 20 pour MK1 à MK4, `INGENIERIE_REQUISE` dans `ethmc_stades.gd`). Stade actif = clé `ethmc_stade_actif` (`STADES.stade`), stade permis par le % = `stade_disponible`.
- Le bouton du mecha en boutique « respire » et affiche « MK2 prêt ! » quand on peut assembler.
- **Cinématique** (`content/cinematique/ethmc_cinematique.gd`, images `ethmc_cine_mk1..4.png`) : silhouette noire, coups (étincelles, secousse, son), flash blanc, révélation en couleurs (c'est là que le stade change), « MK2 ! » et le nom de l'arme. Clic / A / Échap pour passer. Ligne de temps réglable en haut du fichier. À la fin, la boutique se rafraîchit et la fenêtre du mecha se rouvre.

## À venir (note du 11/12, avant le Pilote)

Lot 4.3 : remplacé par les 6 tas de ferraille. Coop (boutons Installer et fenêtre). Boutique qui favorise les pièces incomplètes. Cinématique : version 2 avec les dessins du pilote au travail et des sons dédiés.
