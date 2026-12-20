# Super Guerrier (Ethinil) — terminé le 13/12/2026

Une patate qui se bat à mains nues et monte en PALIERS en restant immobile (« Éveil intérieur »). Les paliers ne se perdent jamais.

Dépend de **Ethinil-Transformations** et **Ethinil-BrotatoTweakSuite** (ex-Signature et CompactClasses), et des DLC Abyssal Terrors et Primal Dread. Préfixe : `ethsg_`.

## Fiche (dans l'ordre)
- **Manque d'entraînement :** −20 % Dégâts, −5 Armure, −20 % Vitesse, −5 % Vitesse d'attaque, −10 % Esquive, −10 % Critique, −10 Portée (un fichier `super_guerrier_malus_*.tres` par malus, effet du jeu avec la clé de la stat : `stat_percent_damage`, `stat_armor`, `stat_speed`, `stat_attack_speed`, `stat_dodge`, `stat_crit_chance`, `stat_range`).
- Ne peut utiliser que des armes Mains nues (Bannir avec `Allowed Classes = set_unarmed`). Commence avec le **Singe Mignon**.
- **Éveil intérieur :** 6 paliers de 40, 55, 75, 80, 85, 90 s immobile (case Seconds de `paliers/super_guerrier_concentration_N.tres`).
- **Par palier** (cumulatif, `paliers/super_guerrier_stats_N.tres`) : +10 % Dégâts et Vitesse ; +2 % Vitesse d'attaque ; +3 % Critique, Esquive et Vol de vie ; +2 à toutes les autres stats (PV max, Régénération, Dégâts mêlée / distance / élémentaires, Ingénierie, Armure, Portée, Chance, Récolte).
- **Esprit troublé :** chaque coup reçu retire 2 s de jauge (`Hit Penalty Seconds`).
- **Dos au mur :** à moins de 200 px d'un bord, la jauge monte 2× moins vite (`Edge Distance` / `Edge Multiplier`) ; le Power Level 9000 bipe et clignote.
- **Force universelle :** pendant la concentration, les matériaux, fruits et caisses autour s'élèvent puis sont récoltés (preset `ethtr_preset_levitation`) ; sa portée de ramassage normale reste à 150 px, la stat agrandit la zone de lévitation, qui dépasse toujours la portée de ses armes.
- **Téléportation éclair :** quand il esquive, il se téléporte à l'abri.

Bilan des malus : Dégâts et Vitesse compensés au palier 2, Vitesse d'attaque et Armure au palier 3, Esquive et Critique au palier 4, Portée au palier 5.

## Effets cachés (aucune ligne sur la fiche)
- **Poing de puissance favori** (`super_guerrier_arme_favorite.tres`, script `content/boutique/ethsg_effet_arme_favorite.gd`, extension `extensions/item_service.gd`) : quand la boutique tire une arme de rang III ou IV (les seuls rangs du Poing de puissance), 30 % de chances (**Chance**) qu'elle soit remplacée par le Poing de puissance du même rang, sauf s'il est banni.
- **Pas de chapeau** (`super_guerrier_sans_chapeau_appearance.tres` + `ethsg_sans_chapeau.png` transparent) : apparence invisible dans l'emplacement 4 (chapeau), priorité 999, pour que rien ne cache ses cheveux. Même astuce que « Coquet » de la Rose Écarlate. Un objet de tête sans emplacement (ex. bandage de la Blessure à la tête) s'afficherait encore : il faudrait « Cacher des apparences » de Transformations.

## Fichiers
- `content/characters/super_guerrier/super_guerrier_data.tres` : la fiche.
- `.../paliers/` : pour chaque palier, sa Concentration (temps, pénalité), ses stats, sa couleur, ses cheveux, sa cinématique.
- `.../super_guerrier_indicateur.tres` : la jauge « Power Level » (mode SEGMENTS), sous le bloc PV.
- `.../jauge/` : ses images (cadre, case, reflets, chiffres, écran fissuré, fentes rouges d'alerte).
- `.../cheveux/` : les 6 coiffures de palier.
- `translations/sg.csv` : les textes (EN / FR).
- `extensions/` : `main.gd` (téléportation), `item_service.gd` (Poing de puissance), `weapon_selection.gd` (armes de départ).

## Aura et son
- Pendant qu'il se concentre : aura de ki en cône (preset `ethtr_preset_aura_ki` de Transformations), blanche au palier 0 puis de la couleur des cheveux actuels, qui grandit avec la jauge.
- À chaque montée de palier : `ethsg_transformation.mp3` (joué en entier, même après la cinématique).
- Cinématique (`super_guerrier_cinematique_longue.tres`, utilisée par les 6 paliers) : voile sombre, faisceaux de la couleur actuelle qui tourbillonnent et convergent sur lui, flash blanc et tremblement, puis onde de choc de la nouvelle couleur ; la patate monte, blanchit et fait « pop » (Envol blanc). `super_guerrier_cinematique_courte.tres` n'est plus utilisée.

## Le compteur
5 → 400 → 1 000 → 1 800 → 3 000 → 5 500 → 9 000 (« It's over 9000 ! »). Il suit la jauge entre deux paliers (et baisse quand on prend un coup). À 9 000, il clignote puis l'écran se fissure, pour le reste de la partie.

## Marge de fin de vague
`End Of Wave Margin = 0.5` : une jauge remplie dans la dernière demi-seconde fait monter au début de la vague suivante.

## Téléportation éclair
Quand il **esquive**, il disparaît dans des traits de lumière et réapparaît à l'endroit le plus sûr autour de lui.
- `content/teleportation/ethsg_effet_teleportation.gd` : l'effet (sa ligne sur la fiche + tous les réglages). Réglé dans `.../super_guerrier_teleportation.tres`, posé dans les Effects du perso.
- `content/teleportation/ethsg_teleportation_noeud.gd` : le nœud d'un joueur (un par joueur en coop), créé à chaque vague par `extensions/main.gd`. Il écoute `took_damage` et ne réagit qu'aux esquives. Commandes coupées pendant les 0,3 s où la patate est invisible.
- `content/teleportation/ethsg_traits.gd` : les traits de lumière (dessinés avec `draw_line`, sans shader ni image), de la couleur des cheveux actuels (noirs au palier 0, cœur blanc).
- `.../ethsg_teleportation.wav` : le son (1 s, fondu de sortie), pitch ±10 % et volume un peu variable à chaque fois.
- Destination : **Candidates** points entre **Min / Max Distance** ; on garde le plus loin des monstres, un point à moins de **Wall Distance** d'un bord perd **Wall Penalty** px ; si aucun point loin des murs n'a **Danger Distance** de marge, on prend le plus sûr, mur compris.
- **Cooldown** = 1 s entre deux téléportations. Elle compte comme un mouvement (`ethtr_signaler_mouvement` de Transformations) : la jauge fait une pause et les matériaux en lévitation retombent.

## Son de concentration
Un « Mmmmm » synthétisé (bouche fermée, comme un « Om ») qui monte en puissance avec la jauge : réglé dans `.../super_guerrier_son_concentration.tres` (case « Charge Sound » de la transformation), deux boucles de 4 s dans `.../son/` : `ethsg_concentration_douce.ogg` (jauge vide) et `ethsg_concentration_forte.ogg` (jauge pleine). Le mélange, le volume (−5 → +4 dB) et la hauteur (0,95 → 1,10) suivent la jauge : il se met en pause quand il bouge, recule quand il est touché, s'arrête au palier.

## Textes de la fiche
Même convention que le Berserker, avec le module **Signature** de Brotato Tweak Suite : seul le nom de la capacité est en couleur, `[c=super_guerrier]Nom :[/c]` (couleur définie dans `signature_palette.tres`) ; les noms de stats viennent du jeu (`[tr=STAT_…]`, `[tr=PICKUP_RANGE]`, `[tr=WEAPON_CLASS_UNARMED]`) ; les malus en `[color=red]` ; on s'adresse au joueur (« vous »). Éveil intérieur : « Text Color » = None et les bonus en « Text Args » : `{0}` +10 (Dégâts, Vitesse), `{1}` +3 (Critique, Esquive, Vol de vie), `{2}` +2 (autres stats), `{3}` +2 (Vitesse d'attaque), tous en vert.

## Historique de l'équilibrage
- Temps des paliers : 20/30/40/60/80/120 → 30/45/65/70/75/80 (25/11) → +30 s → −15 s (45/60/80/85/90/95, 26/11) → −15 s (30/45/65/70/75/80) → +5 s (35/50/70/75/80/85) → +5 s (40/55/75/80/85/90, 13/12).
- Pénalité de coup : 3 s → 2 s (12/12).
- 12/12 : trop dur en Danger 5 (mort avant le premier palier, puis en vague 10) → malus et bonus revus plusieurs fois le même soir jusqu'aux valeurs ci-dessus.
