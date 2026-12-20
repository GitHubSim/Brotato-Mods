# Transformations (Ethinil) — bibliothèque pour moddeurs Brotato

Ce mod n'ajoute aucun contenu : il permet à **n'importe quel personnage** de se transformer pendant une vague.

## Utilisation rapide

1. Dans le `manifest.json` de votre mod : `"dependencies": ["Ethinil-Transformations"]`.
2. Créez un `.tres` avec le script `content/ethtr_effet_transformation.gd` (ou un script qui en hérite) et ajoutez-le aux **Effects** de votre personnage.
3. Réglez-le dans l'Inspecteur :
   - **Transformation Name** : écrit sur la patate pendant la transformation (`get_meta("ethinil_transformation")`), pour vos armes et objets ;
   - **Trigger** / **Return Trigger** : glissez un `.tres` du dossier `content/declencheurs/` (`ethtr_mi_vague.tres`, `ethtr_fin_vague.tres`…) ;
   - **End Of Wave Margin** : une transformation qui tombe dans les X dernières secondes n'a pas lieu tout de suite ; **Postpone To Next Wave** cochée = elle est reportée au début de la vague suivante (Loup-garou), décochée = elle est annulée pour cette vague (Magical Girl) ;
   - **Cinematic** : un `.tres` avec le script `content/cinematique/ethtr_cinematique.gd` (pause, durées, jingle, pile de couches, animation de la patate) ;
   - **Form Effects** : ce qui change pendant la forme (`content/formes/`) : stats, fusion des armes en une ou plusieurs armes modèles, de mêlée ou à distance (règles Sum / Best / Average / Model / Diminishing par stat ; Diminishing = la meilleure valeur × taux, la 2e × taux², etc. ; « Excluded Effect Keys » : effets non copiés, par défaut `break_on_hit` ; « Show In Inventory » : le menu pause montre les armes fusionnées ; classes : celles du modèle, des classes choisies et/ou celles des armes absorbées (les plus représentées d'abord), avec un maximum facultatif ; pour une arme de plus de 3 classes, le panneau de classes du jeu est remplacé par un tableau compact, grâce au module Compact Classes de **Ethinil-BrotatoTweakSuite**, dont Transformations dépend ; groupes `"1,2,3"`, `"*"`, `"melee"`, `"distance"`, `"classe:set_precise"`, combinables avec `;`, ou `"modele"` pour ajouter une arme sans rien absorber ; option « Keep Unabsorbed » ; option **« Allow Weapon Swap »** : en boutique, la bulle d'une arme propose « Échanger », on clique ensuite sur une 2e arme et elles échangent leur place, donc leur groupe) ;
   - **Face Human Form / Face Transformed** : images échangées pendant la transformation ;
   - **Indicator** : une image dans le HUD qui montre la progression (`content/indicateur/ethtr_indicateur.gd`) : une image par cran (ex. phases de lune) ou une image qui se remplit, avec un fond en transparence ; position : avec les caisses à traiter du joueur (comme une 1re caisse ; idéal en coop), à côté ou sous le bloc PV du joueur (suit chaque joueur en coop), à droite ou sous le chrono, ou un bord d'écran ; pendant la forme : rien, pulse, jauge qui se vide (suit le « Return Trigger ») ou masqué ;
   - **Form Effects** peut aussi contenir l'effet **Brouillard** (`content/formes/ethtr_forme_brouillard.gd`) : le vrai brouillard de guerre du jeu pendant la forme (**Fog Strength Wave** = l'épaisseur du brouillard de cette vague du jeu, 1 = le plus léger) ;
   - **Form Effects** peut aussi contenir l'effet **Refus de consommables** (`content/formes/ethtr_forme_refus_consommables.gd`) : pendant la forme, le joueur ne ramasse plus les consommables listés dans **Refused Consumables** (par défaut `consumable_fruit`) ; ils restent au sol pour les autres joueurs ;
   - **Tiers** (paliers) : une liste de `.tres` « Palier » (`content/ethtr_palier.gd`) pour une transformation qui monte niveau par niveau et garde le niveau atteint toute la partie. Chaque palier a son **Trigger**, ses **Form Effects** (tout ce que donne ce palier, pas un « en plus »), son **Face** (même rang que Face Human Form ; case vide = image du palier d'avant), sa **Cinematic** et sa **Color** (chrono, et jauge de l'indicateur quand on y va). Avec des paliers, Trigger / Return Trigger / Form Effects / Face Transformed de l'effet sont ignorés ;
     Un palier peut aussi se **quitter** : **Return Trigger** (ce qui fait quitter ce palier ; vide = gardé pour toujours), **Then Tier** (où l'on va : 0 = forme humaine, N = palier N, directement) et **Keep Between Waves** (décoché = retour à la forme humaine dès la fin du chrono de la vague, donc avant la récolte et l'écran des améliorations ; la vague suivante recommence en forme humaine). Coché (par défaut), les **stats** du palier restent appliquées pendant la boutique (fiche, dégâts affichés, Chance du tirage des objets), depuis le 14/12 : le numéro du palier est noté dans la fiche du joueur (effet `ethtr_palier_en_fiche`), sauvegardée avec la partie, donc « Continuer » et « Réessayer la vague » retrouvent le bon palier. Un effet de forme fait maison choisit avec `garde_en_boutique()` (faux par défaut = retiré en fin de vague et remis à la suivante). Exemple, le Berserker : palier 1 Rage (Trigger = jauge de kills, Return Trigger = jauge de kills en mode Drain, Then Tier = 2), palier 2 Fatigue (Return Trigger = jauge de temps de 5 s, Then Tier = 0). Revenu en forme humaine, on écoute de nouveau le Trigger du palier 1 ;
   - **Theme Color** : la couleur du perso : chrono pendant la forme et ligne de cet effet dans la description.
   - **Text Args** : valeurs glissées dans le texte à la place de `{0}`, `{1}`… (ex. des durées `[ "8", "5" ]`).
   - **Text Arg Signs** : la couleur de chaque valeur, comme le jeu : Positive (vert), Negative (rouge), Neutral.

## Les familles (utilisables telles quelles ou extensibles)

| Famille | Base (à étendre) | Fournis |
|---|---|---|
| Effet | `content/ethtr_effet_transformation.gd` | — (remplacez `transformer()` / `detransformer()`) |
| Effet « Texte » (titre dans la description, couleur au choix) | `content/ethtr_effet_texte.gd` | — |
| Effet « Affichage » (s'écrit comme un effet de stat du jeu, sans s'appliquer) | `content/ethtr_effet_affichage.gd` | — |
| Effet de forme (case « Form Effects ») | `content/formes/ethtr_forme.gd` | stats (Human Form annulées / Transformed ajoutées / Bonus Per Transformation = valeur × numéro de la transformation dans la partie, pendant la forme / Gain Per Transformation = gagné pour de bon à chaque transformation), fusion d'armes, **classes partagées** (`ethtr_forme_classes_partagees.gd` : pendant la forme, chaque arme compte pour les classes de toutes les autres, comme le Vagabond ; à placer AVANT la Fusion dans Form Effects), brouillard (« Fog Strength Wave » pendant la forme ; « Strength Before Form » = brouillard permanent avant la forme, une épaisseur par cran du Trigger, qui s'éclaircit en douceur : c'est le vrai brouillard du jeu, comme l'Homme des cavernes, donc la stat Visibilité, les feux, structures et explosions l'éclairent), refus de consommables |
| Déclencheur | `content/declencheurs/ethtr_declencheur.gd` | mi-vague, fin de vague, **Moment de la vague** (`ethtr_declencheur_moment_vague.gd` : « Moment » = part de la vague écoulée, 0,5 = moitié ; « Seconds Earlier By Stat » = un « Valeur selon une stat » qui l'avance de N secondes, ex. 1 s par tranche de 2 Vitesse, ou la retarde si la valeur est négative ; « Earliest Second » = jamais avant cette seconde), jauge de temps à crans (« Seconds Per Tree » : secondes gagnées par arbre abattu, avant la forme ; « Trees While Transformed » : les arbres abattus pendant la forme comptent aussi, en coulisse, avec Reset Mode = On Transformation ; « Fill While Transformed » : la jauge continue d'avancer pendant la forme, 0 = gelée, 0,5 = moitié moins vite ; avec « Reset Mode = On Transformation », ex. la lune du Loup-garou), **Jauge de kills** (`ethtr_declencheur_jauge_kills.gd` : mode Fill = les ennemis tués remplissent la jauge, elle redescend sans kill pendant « Decay Delay » ; mode Drain = elle part pleine, se vide en « Drain Seconds », chaque kill la recharge de « Refill Per Kill », dans la limite de « Max Refill » par rage (0 = sans limite) ; une élite / un boss compte « Elite Kill Value » kills ; « Use Enemy Value » : un ennemi normal compte pour son poids dans le jeu (« value » de sa fiche de stats : 1 petit, 3 gros…), plafonné à « Max Enemy Value » ; en option, comptés en kills / secondes plutôt qu'en part de jauge : « Kills To Fill By Stat », « Decay Kills Per Second » (baisse en kills par seconde, une grande jauge ne se vide pas plus vite qu'une petite), « Refill Seconds Per Kill » (secondes de forme rendues par kill)) ; **Valeur selon une stat** (`ethtr_duree_selon_stat.gd` : Stat, Value At 0, Value At 100, en ligne droite, stat plafonnée ; **Step** = par paliers, la stat est arrondie vers le bas au multiple de Step, ex. 25 = paliers de 25 % ; **Allow Negative** = la ligne droite continue sous 0 pour une stat négative) à poser dans « Drain Seconds By Stat » / « Kills To Fill By Stat » (jauge de kills), « Seconds Per Step By Stat » (jauge de temps) ou « Segment Count By Stat » (indicateur SEGMENTS) pour une valeur qui dépend d'une stat du joueur (vide = valeur fixe), **Concentration** (se remplit quand le joueur ne bouge pas ; en mouvement : Pause / Drain / Reset ; Hit Penalty = part perdue par coup reçu, Hit Penalty Seconds = secondes perdues par coup ; Edge Distance / Edge Multiplier = remplissage ralenti près des bords de l'arène, signalé par `alerte()`) |
| Indicateur | `content/indicateur/ethtr_indicateur.gd` (remplacez `creer_noeud()`) | images par cran, remplissage, **SEGMENTS** (cadre décoré + cases qui s'allument en dégradé, visage du palier visé dans un rond, compteur à chiffres avec image finale, image d'alerte qui clignote ; ou cases **dessinées**, une image par case, en nombre variable) |
| Couche de fond | `content/couches/ethtr_couche.gd` | voile, éventail, étoiles, gerbe, image (grandit puis rapetisse), **Slide** (image qui glisse depuis un bord ou se dévoile, puis s'arrête), **Band** (bande qui s'ouvre et se referme), **Flash** (écran qui s'illumine) |
| Effet « Bannir » (armes retirées de la boutique, par id, par clé d'effet, par classe `banned_classes` (ex. `set_ethereal`), par script de comportement `banned_behaviors` (nom du fichier, ex. `animated_hitbox_shooting_behavior.gd` = les armes dont la zone de frappe suit une animation, comme le Fléau ou le Fouet, et celles qui en héritent), ou liste blanche de classes `allowed_classes`, ex. `set_unarmed`) | `content/ethtr_effet_bannir.gd` | — |
| Animation de la patate | `content/animations/ethtr_animation.gd` | tweens |

Un `.tres` est partagé entre les joueurs : ne gardez rien dans les variables d'un déclencheur ou d'une couche. Utilisez le dictionnaire `etat` (déclencheurs) ou le nœud créé par `creer()` (couches).

## Indicateur en mode SEGMENTS

Pour une jauge « tableau de bord » (ex. le Power Level du Super Guerrier). Toutes les positions sont en pixels de l'image **Frame** ; le tout est réduit à **Size**. Conseil : dessinez vos images à 2× la taille affichée.

- **Frame** : le cadre, cases éteintes comprises.
- **Segment Image** (blanche, teintée par le jeu) + **Segment Shine** (reflets, jamais teintés), **Segment Count**, **Segment Position** (coin haut-gauche de la 1re case), **Segment Step** (d'une case à la suivante).
- **Segment Gradient** : couleur de chaque case selon sa place (vide = couleur du palier visé).
- **Show Icon / Icon Center / Icon Size / Icon Face Rank** : le visage du palier visé dans un rond. **Icon Trim** (coché) recadre l'image sur sa partie visible avant de l'agrandir (les visages font 200×200 avec beaucoup de vide).
- **Counter Values** : une valeur par palier atteint (0, 1, 2…), le compteur suit la jauge entre deux. **Counter Digits** : planche de 11 chiffres (0-9 puis le chiffre « éteint »). **Max Image** + **Max Blink Time** : au dernier palier, le nombre clignote puis laisse place à cette image.
- **Alert Image** + **Alert Blink Speed** : clignote quand le déclencheur signale une gêne (`alerte()`).

**Cases dessinées** (ex. la jauge de rage du Berserker) : au lieu d'un cadre et d'une case blanche teintée, chaque case a ses propres images, affichées telles quelles.
- **Segment Images** (cases pleines) + **Segment Empty Images** (cases vides, toujours dessous), par paires de même forme. Case 1 = 1re image, etc. ; s'il y a plus de cases que d'images, on recommence au début.
- **Frame** devient facultatif : chaque image peut porter son propre contour, et avec le bon **Segment Step** les contours voisins se rejoignent. Sans cadre, **Size.y** = hauteur à l'écran, la largeur suit le nombre de cases (sans dépasser **Size.x**).
- **Segment Count By Stat** : nombre de cases selon une stat (« Valeur selon une stat », arrondi). Mettez la même ressource que la durée de la forme, et une case = une seconde.
- **Segment Partial Fill** (coché) : la case en cours se remplit de bas en haut ; décoché, elle s'allume d'un coup.
- **Dim During Tiers** + **Dim Color** : pendant ces paliers (leur « Tier Name », ex. `fatigue`), les cases pleines sont assombries.

Fonctions publiques du moteur utilisées (utiles pour un indicateur fait maison) : `ethtr_progression`, `ethtr_palier`, `ethtr_nombre_paliers`, `ethtr_couleur_jauge`, `ethtr_visage_vise`, `ethtr_alerte`, `ethtr_palier_atteint`.

## Plusieurs indicateurs

« Indicator » reste l'indicateur principal ; la liste « Indicators » en
ajoute autant qu'on veut. Chacun choisit son emplacement (« Anchor ») :
à côté des PV, sous les PV, à droite du chrono, sous le chrono, un des six
bords d'écran, ou avec les caisses. Deux indicateurs du **même joueur** au
**même emplacement** se rangent l'un après l'autre (dans l'ordre :
« Indicator », puis la liste), en s'éloignant de ce qu'ils longent :
- à côté des PV : vers le centre de l'écran (horizontal) ;
- sous les PV : vers le bas (J1/J2) ou vers le haut (J3/J4) ;
- chrono : vers la droite ou vers le bas ;
- bords : vers l'intérieur de l'écran.
L'écart entre deux indicateurs est le « Gap » du second.

Indicateur fait maison : un script qui hérite de
`content/indicateur/ethtr_indicateur.gd` et remplace `creer_noeud()`, avec
un nœud qui hérite de `ethtr_indicateur_noeud.gd` et remplace
`afficher(p)`. Il garde le placement, le rangement et le masquage hors
vague. Exemple : la jauge d'âmes du Berserker (Ethinil-Berserker,
`jauge_ames/`), qui ne suit pas la transformation.

## Aura de charge

Une aura animée autour de la patate pendant que la jauge se remplit (case **Aura** de la transformation). Preset prêt à l'emploi : `presets/aura/ethtr_preset_aura_ki.tres` (aura de ki en cône, comme le Super Guerrier).

- **Flames / Sparks / Wave / Lightning** : flammes (derrière et devant la patate), flammèches, onde, petits éclairs. Cochez ce que vous voulez.
- **Base Color** : couleur avant le 1er palier ; **Follow Tier Color** : ensuite, couleur du palier ATTEINT.
- **Visible When** : While charging (jauge qui se remplit, ex. Concentration immobile) ou Always.
- **Grow With Gauge / Min Intensity / Min Scale** : l'aura grandit avec la jauge. **Fade Speed** : vitesse d'apparition / disparition. **Opacity** : opacité générale (1 = opaque).
- Images : planches blanches de **Frames** images côte à côte (le jeu les teinte), les « Core » restent blanches. **Offset / Size** : position et taille.
- Côté **palier** : **Aura Color** (couleur de l'aura à ce palier, sinon sa Color), **Aura Size**, et **Aura Outline Color / Aura Outline Size** : un contour (copie plus grande de l'aura, derrière elle) pour qu'une aura sombre reste visible sur un fond sombre.

Fonctions publiques ajoutées : `ethtr_couleur_actuelle`, `ethtr_en_charge` (et `en_charge()` côté déclencheur), `ethtr_signaler_mouvement(player_index)` : un déplacement qui ne vient pas du clavier (téléportation…) envoie l'événement « mouvement » au déclencheur en cours ; une Concentration le compte comme si le joueur avait bougé pendant 0,15 s (pause de la jauge, `en_charge()` à false, les matériaux en lévitation retombent).

## Lévitation des matériaux

Case **Levitation** de la transformation (preset `presets/levitation/ethtr_preset_levitation.tres`) : pendant que la jauge se remplit, les matériaux autour de la patate s'élèvent (chacun après un délai et à une vitesse au hasard), avec une ombre au sol qui rétrécit ; arrivés à **Lift Height**, ils filent vers la patate et sont ramassés normalement. Si elle bouge ou prend un coup, tout retombe à sa place.

**Lift Consumables** : les consommables lévitent aussi (fruits, fruits de mutation, caisses…), exactement comme les matériaux, avec une ombre à la taille de leur image.

- **Lock Pickup Range** : la portée de ramassage normale reste à 150 px. **Radius Per Tier** : zone = 150 × (1 + Portée de ramassage %) × le multiplicateur du palier atteint (1re case = palier 0).
- **Speed Min / Max**, **Delay Max**, **Fall Speed**, **Float Amount**, **Shadow Size / Min / Color**.
- En vol, un matériau n'est détectable par rien (ni la patate, ni le Lootworm) ; en fin de vague il est relâché et aspiré comme les autres.

## Couches Beams et Shockwave, couleurs des paliers

- **Beams** (`ethtr_couche_faisceaux.gd`, preset `ethtr_preset_faisceaux_tourbillon`) : des faisceaux en anneaux concentriques autour de la patate, qui tournent de plus en plus vite en se rapprochant et convergent au centre à la bascule. Réglages : Beams Per Ring, Ring Radius, Perspective, Beam Width, Height Start / End, Turns, Spin Curve, Converge Curve, Front Opacity… Les faisceaux de la moitié arrière passent derrière la patate, ceux de l'avant devant.
- **Shockwave** (`ethtr_couche_onde_choc.gd`, preset `ethtr_preset_onde_choc`) : ondes de choc au sol + lueur, à la bascule par défaut.
- **Color Source** (Custom / Before / After) : la couche prend sa propre couleur, celle du palier d'AVANT la montée, ou celle du palier ATTEINT. Le moteur les transmet au lecteur (`couleur_avant`, `couleur_apres` dans ctx) ; au palier 0, « avant » = la Base Color de l'aura.
- **Shake** (`ethtr_couche_tremblement.gd`, preset `ethtr_preset_tremblement`) : fait trembler l'écran (At, Duration, Intensity en pixels, Fade Out) ; respecte l'option « Tremblement de l'écran » du jeu.
- Animation **Envol blanc** (`ethtr_preset_envol_blanc`) : l'animation Tweens avec 0 tour : la patate monte, blanchit, redescend et fait « pop », sans pirouette.

## Presets (recettes prêtes à l'emploi)

Dossier `presets/` : des cinématiques complètes et les briques qui les composent, avec des images **placeholder** (`presets/images/`) à remplacer par les vôtres.

| Cinématique (`presets/cinematiques/`) | Contenu |
|---|---|
| `ethtr_preset_cinematique_magique.tres` | voile bleu nuit, étoiles, la patate tourne 3 fois en devenant blanche, gerbe d'étincelles au moment fort |
| `ethtr_preset_cinematique_pleine_lune.tres` | voile sombre, un grand rond lumineux qui grandit puis rapetisse, petit « pop » |
| `ethtr_preset_cinematique_katana.tres` | voile sombre, bande noire au milieu, un katana qui se dégaine (Slide en mode Wipe), flash blanc au moment fort |
| `ethtr_preset_cinematique_eclair.tres` | voile sombre, un éclair qui tombe du haut sur la patate (Slide, Wipe depuis le haut), étincelles électriques et flash à l'impact |

Briques : `presets/couches/` (voiles, étoiles, gerbes, rond, bande, katana, éclair, flash) et `presets/animations/` (toupie blanche, pop).

**Animation Tweens** en bref : **Spin Style** Roll (tourne dans le plan de l'écran, comme une roulade) ou Pirouette (tourne autour d'un axe vertical, comme une danseuse : l'image s'affine puis se retourne) ; **Turns Long / Short** (nombre de tours) ; **Rise Height** (en pixels : elle s'élève pendant qu'elle tourne puis redescend à la bascule, 0 = reste au sol). La toupie blanche est réglée en Pirouette, 14 px.

Trois façons de s'en servir :
1. **Tel quel** : glissez le preset dans la case **Cinematic** de votre effet Transformation. Il suivra les mises à jour de la bibliothèque.
2. **Copier puis modifier** : dupliquez le `.tres` dans votre mod (ou, dans l'Inspecteur, menu de la case → **Make Unique**), puis changez l'image, le son (**Jingle**), les couleurs, les moments… Plus rien ne bouge sans vous.
3. **Composer** : créez votre cinématique et piochez des briques dans `presets/couches/` et `presets/animations/`.

Godot 3 ne sait pas faire « hériter » un `.tres` d'un autre : pour une variante, on copie (2) ou on écrit un petit script qui `extends` une famille et change ses valeurs par défaut.

**Slide** en bref : **Motion** Slide (l'image entière arrive d'un bord) ou Wipe (elle se dévoile depuis un côté) ; **Enter From** ; **Target** centre de l'écran ou patate + **Target Offset** (en part de la hauteur de l'écran) ; **Start At / Arrive At** (en part de la cinématique) ; **Transition / Easing** (comme les Tweens de Godot : Expo Out = arrive vite et freine sec, Back Out = dépasse un peu, Bounce Out = rebondit) ; **Exit Mode** Stay / Fade Out / Exit Opposite Side / Go Back ; **Glow** au moment fort.

## Signaux

Sur la scène de combat (`main`) : `ethtr_transformation_commencee(player_index, nom)` et `ethtr_transformation_finie(player_index, nom)`.
Fonctions publiques : `ethtr_effet(player_index)`, `ethtr_est_transforme(player_index)`, `ethtr_progression(player_index)` (0 à 1, -1 = rien).

Un déclencheur donne sa progression avec `progression(etat, contexte)` : c'est tout ce dont l'indicateur a besoin.

Événements envoyés aux déclencheurs (`evenement(nom, etat, contexte)`) : `debut_vague`, `mi_vague`, `fin_vague`, `transformation`, `return_trigger`, `coup` (contexte `degats`), `kill` (un ennemi tué par CE joueur ; contexte `elite` = true pour un boss / une élite).
Fonction publique ajoutée : `ethtr_palier_a_quitter(player_index)` (le perso est sur un palier avec Return Trigger).

## Préfixe

Tout ce qui est ajouté au jeu commence par `ethtr_` : les extensions de `main.gd` de tous les mods partagent le même objet.

## Noms des réglages
Les cases de l'Inspecteur sont en anglais (pour les moddeurs du monde entier) ; les commentaires des scripts restent en français.

## Son de charge (`content/son/ethtr_son_charge.gd`)

Case « Charge Sound » d'une transformation. Un son en boucle qui accompagne le remplissage de la jauge (déclencheur « en charge ») et monte en puissance avec elle, sans fichier long : deux courtes boucles de même durée, **Soft Loop** (jauge vide) et **Strong Loop** (jauge pleine, facultative), mélangées selon la jauge ; **Volume Min / Max** (dB) et **Pitch Min / Max** suivent aussi la jauge. **Fade Time** : fondu quand la charge s'arrête ou reprend (le son se met en pause et repart du même endroit). **Follow Time** : le son glisse quand la jauge recule (coup reçu). **Bus** : « Sound » = volume des effets du jeu. Exemple : le Super Guerrier.

## Lévitation : portée des armes et consommables

- **Add Weapon Range** (coché) : la zone de lévitation = la zone habituelle + la portée (« Max Range ») de l'arme du joueur qui tape le plus loin. On soulève donc toujours plus loin qu'on ne frappe.
- **Scale At Top** : taille de l'image une fois en haut (1 = ne rapetisse pas, réglage du SG ; 0,6 = 60 %). La taille d'origine est rendue au ramassage ou à la chute.
- **Lift Consumables** (coché) : les consommables (fruits, fruits de mutation, caisses…) lévitent et sont récoltés exactement comme les matériaux (ce sont tous des `Item` du jeu, rangés dans `_consumables` de main). Leur ombre est à la taille de leur image (une caisse a une plus grande ombre qu'un fruit) ; les ombres rétrécissent quand l'objet monte.
