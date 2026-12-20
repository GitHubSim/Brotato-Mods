# Interlude

Bibliothèque pour moddeurs : joue un moment spécial (intro, dialogue, mouvement de caméra…) juste avant une vague choisie, ou comme vague bonus. Elle n'ajoute aucun contenu à elle seule.

## Ajouter un interlude à son mod

1. Dans `manifest.json` : `"dependencies": ["Ethinil-Interlude"]`.
2. Dans Godot, dock FileSystem, clic droit sur son dossier > **New Resource… > Resource**. Dans l'Inspecteur, mettre dans **Script** une des étapes de `content/etapes/` (tableau plus bas), puis la régler. Une ressource par étape.
3. Créer une ressource avec le script `content/ethin_interlude.gd`. Choisir **Before Wave**, puis glisser les étapes dans **Steps**, dans l'ordre.
4. Dans le `_ready` de son `mod_main.gd` :

```gdscript
const ETHIN = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")

func _ready() -> void:
	ETHIN.ajouter_interlude("res://mods-unpacked/MonMod/mon_interlude.tres")
```

Modèle à copier : le dossier `exemple/` (avec les placeholders : un vrai mod met ses propres dessins dans son dossier, Interlude n'en fournit pas). Trois interludes d'exemple, qui se jouent avant la vague 2, seulement depuis l'éditeur Godot : choisissez-en un avec la constante `EXEMPLE_DANS_L_EDITEUR` de `mod_main.gd`.

| Valeur | Fichier | Ce qu'il montre |
|---|---|---|
| `"intro"` | `exemple/ethin_exemple_intro.tres` | une intro de vague : fondu, mouvement de caméra, cinématique, dialogue (dont le perso du joueur), retour sur les joueurs |
| `"jouable"` | `exemple/ethin_exemple_jouable.tres` | une vague bonus : puzzle de lumière, flash et tremblement, éveil, boss, gemme lâchée à ramasser et brandir, puis la boutique |
| `"tout"` | `exemple/ethin_exemple.tres` | les deux à la suite |
| `""` | — | aucun (pour tester d'autres mods tranquillement) |

Les autres fichiers de `exemple/` sont les étapes : un même fichier peut servir dans plusieurs interludes (ex. le fondu d'ouverture).

## Réglages de l'interlude (`ethin_interlude.gd`)

| Réglage | Rôle |
|---|---|
| Before Wave | la vague qu'il précède |
| Counts As Wave | décoché : juste un moment en plus, puis la vague commence. Coché : une vague en plus, sans ennemis, comme avec le Sablier (Récolte, effets de fin de vague, améliorations), puis la vague prévue. À partir de la vague 2 |
| Shop After | seulement avec Counts As Wave. Coché : la boutique s'ouvre avant la vague prévue. Décoché : on enchaîne directement |
| Start Delay | temps laissé au décor pour s'installer. Avant la vague 1, mettre environ 1 : le personnage tombe du ciel (sauf avec *Skip Landing*) |
| Skip Landing | vague 1 : pas d'arrivée en parachute, le personnage est déjà debout |
| Only Speaker Visible | en coop, seul le joueur qui parle est à l'écran ; les autres sont cachés et figés jusqu'à la fin |
| Replay On Retry | le rejouer après « Réessayer la vague » |
| Bar Height, Bar Seconds | hauteur et vitesse des barres noires |
| Steps | les étapes |

## Les étapes

| Script | Ce que ça fait |
|---|---|
| `ethin_cinematique.gd` | des phrases qui s'enchaînent toutes seules |
| `ethin_dialogue.gd` | des répliques (`ethin_replique.gd`) avec portrait et nom |
| `ethin_image.gd` | un dessin, ou une scène à soi (avec un AnimationPlayer par exemple) |
| `ethin_animation.gd` | une suite d'images jouée sur la carte ; s'il y a déjà un objet à cet endroit, c'est lui qui s'anime |
| `ethin_marche.gd` | le personnage avance tout seul jusqu'à un point de la carte (*Stop Distance* : s'arrêter avant ; *Only Speaker* : seulement celui qui parle ; *Speed Factor* : plus lent ou plus rapide ; *Camera Zoom* : la caméra le suit avec ce zoom, et continue après l'étape jusqu'au prochain mouvement de caméra). Le jeu n'est pas figé pendant la marche : dans le même groupe, un fondu doit avoir *Freeze Game* décoché |
| `ethin_mouvement_camera.gd` | un mouvement tout fait : zoom avant / arrière, travelling (gauche, droite, haut, bas), vers un point de la carte, toute la carte, retour sur les joueurs |
| `ethin_fondu.gd` | fondu d'ouverture, fondu de fermeture, flash (couleur au choix) |
| `ethin_tremblement.gd` | l'écran tremble |
| `ethin_changer_filtre.gd` | met un filtre et des effets sur l'image (voir « Filtres et effets » plus bas), en *Seconds*. *Keep After Interlude* décoché : à la fin, on revient à ce qu'il y avait avant |
| `ethin_toucher.gd` | jouable : s'approcher de tous les objets d'une liste (`ethin_objet.gd`), pour les ramasser ou pour aller quelque part. Un objet avec *Weapon Id* (ex. `weapon_ethbk_soulreaver`) devient, une fois ramassé, cette arme dans les mains du joueur (s'il l'a), immobile, jusqu'à la fin. Pour attirer l'œil : *Cursed* (particules des armes maudites, à *Curse Point* sur l'image), *Outline Color* (le contour des armes), *Pulse Seconds* et *Pulse Color* |
| `ethin_puzzle_lumiere.gd` | jouable : tourner et pousser des statues à bouclier (`ethin_statue.gd`) pour envoyer un rayon sur une gemme |
| `ethin_boss.gd` | jouable : battre une élite ou un boss, du jeu ou d'un mod |

Réglages communs à toutes :

| Réglage | Rôle |
|---|---|
| Freeze Game | coché : jeu en pause. Décoché : les personnages peuvent bouger, mais la vague attend |
| Show Bars | les barres noires (elles cachent l'interface du jeu) |
| Play With Next | se joue en même temps que l'étape suivante |
| Can Skip | le joueur peut la passer |
| Allow Weapons | décoché : armes rangées. Les structures (tourelles, mines) attendent toujours la vague, ou un boss |

Quand plusieurs étapes se jouent ensemble : une seule avec Freeze Game suffit à figer le jeu, une seule avec Show Bars suffit à montrer les barres, et toutes doivent avoir Can Skip pour qu'on puisse passer.

Une image avec **Seconds** à 0 reste affichée aussi longtemps que les étapes jouées avec elle.

**Textes** : une clé de traduction (ou du texte direct). `{perso}` est remplacé par le nom du personnage du joueur qui parle : le joueur 1, sauf si l'interlude réécrit `joueur_qui_parle()` (une quête : en coop, celui qui l'a acceptée). Dans les dialogues, le BBCode marche (`[color=red]`, `[shake]`…), ainsi que `[tremble]`, `[ondule]` et `[tornade]` (mêmes réglages que le module Signature de Brotato Tweak Suite, mais sans dépendre de BTS).

**Réplique** : dans *Speaker*, choisir `Character` et glisser le fichier `…_data.tres` du personnage (nom et icône automatiques), `Current Player` (le personnage du joueur qui parle, voir `{perso}`), ou `Custom` (nom et portrait à soi).

**Étapes jouables** : *Objective* (texte affiché), *Time Limit* (0 = pas de limite ; temps écoulé = pas de récompense, l'interlude continue), *Reward Materials* (par joueur). Freeze Game est ignoré : on peut toujours bouger. Leurs objets sont posés dès le début de l'interlude et restent jusqu'à la fin.

**Puzzle de lumière** : une statue éclairée renvoie la lumière là où elle regarde, à angle droit. Éclairée dans le dos, elle la bloque. Aligner les statues (même x ou même y). *Random Start* mélange les directions de départ, sans vérifier qu'une solution existe : c'est au moddeur de placer les statues pour qu'il y en ait une. *Statue Images* : 8 images (haut, haut-droite, droite, bas-droite, bas, bas-gauche, gauche, haut-gauche ; la statue pivote) ou 4 (haut, droite, bas, gauche). Les cases vides utilisent les **placeholders** du dossier `placeholders/` : des dessins volontairement basiques (bloc gris avec une flèche, gemme, dalle, lueur), juste pour tester. Mettez vos propres dessins.

Les statues sont solides. Avec *Can Push*, une statue se pousse sur un rail entre *Map Point* et *Push To* : laisser de la place aux deux bouts pour que le joueur passe derrière. *Reset Plate* : une dalle au sol ; rester dessus une seconde remet le puzzle au départ.

**Boss** : *Boss Scene* (vide = une élite au hasard de la carte), *Health Percent* et *Contact Damage Percent* (par rapport aux valeurs du jeu à cette vague : avant la vague 11, les élites sont très faibles), *Look* (une autre apparence), *Leftover Image* (s'il apparaît à la place d'un objet : ce qu'il laisse, ex. un socle vide), *Clear Map* (décoché : les statues restent et servent d'abris). Les joueurs peuvent mourir, la partie est alors perdue comme dans une vague ; « Réessayer la vague » reprend au boss. On ne peut pas passer cette étape. Le butin est celui du jeu ; *Drop Crate* décoché : pas de caisse. *Dropped Object* : un objet lâché en plus, à ramasser avec une étape *toucher* qui a *Include Dropped* (et *Hold Up* pour le brandir).

## Filtres et effets (`content/ethin_filtre.gd`)

Une ressource à créer dans l'Inspecteur (ou à copier dans `filtres/` : noir et blanc, vieux film, sépia, vieux film sépia, Mexique, nuit, glitch, sous l'eau, pluie, neige, sang, vieille télé, longue vue). Elle touche le décor et les personnages, jamais les chiffres de dégâts, l'interface, les menus ni les barres noires.

- **Filter** : la couleur de l'image, UN SEUL à la fois : `Black And White`, `Sepia`, `Mexico` (jaune-orangé contrasté), `Night` (bleuté, sombre), `Tint` (les couleurs multipliées par *Tint Color*). *Filter Strength* : 1 = à fond, 0,5 = à moitié.
- **Effets**, autant qu'on veut, avec ou sans filtre (0 = absent, 1 = à fond) : *Film* (grain, rayures, poussières, scintillement, bords sombres), *Glitch* (couleurs qui bavent, et par rafales des bandes qui sautent), *Underwater* (l'image ondule, bleuit, reflets de lumière), *Vignette* (bords sombres), *Rain* (pluie en biais, image un peu assombrie), *Snow* (flocons qui descendent en se balançant), *Blood* (taches de sang sur les bords de l'écran), *Image* + *Image Opacity* (une image étirée sur tout l'écran : cadre, taches… Les zones transparentes du PNG laissent voir le jeu. Exemples : `placeholders/ethin_cadre_vieille_tele.png` et `placeholders/ethin_cadre_longue_vue.png`, utilisés par les filtres tout prêts « vieille télé » et « longue vue ». Pour la vôtre : glissez votre PNG dans la case *Image* de l'Inspecteur).

**Pour essayer** : ouvrir `test/ethin_test_filtres.tscn` dans Godot et F6. Le panneau de gauche règle tout en direct : filtres tout prêts, filtre de couleur, effets, et l'image posée sur l'écran (les cadres d'exemple, ou « Autre image du projet… » pour choisir n'importe quel PNG du projet).

Pendant un interlude : l'étape `ethin_changer_filtre.gd`. Depuis un autre mod, pendant la partie :

```gdscript
const ETHIN = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")
ETHIN.poser_filtre(load("res://mods-unpacked/MonMod/mon_filtre.tres"), 1.0)   # 1 s pour passer
ETHIN.retirer_filtre(0.5)
ETHIN.filtre_actuel()   # null = aucun
```

Le filtre reste d'une vague à l'autre jusqu'au prochain changement, et disparaît à la nouvelle partie. Après avoir quitté le jeu puis « Continuer », il n'est plus là : le mod qui l'a posé doit le reposer.

## Pour le joueur

Espace / Entrée / A : appui court = phrase suivante, appui long = tout passer. En coop, n'importe quel joueur peut le faire.

## Créer sa propre étape

Un script qui hérite de `ethin_etape.gd` (les réglages) et un autre qui hérite de `ethin_etape_noeud.gd` (ce qui se passe : démarrer dans `_ready`, appeler `terminer()` à la fin). Le plus simple à copier : `ethin_tremblement`. Pour un puzzle, hériter de `ethin_etape_jouable.gd` et `ethin_etape_jouable_noeud.gd` ; modèle simple : `ethin_toucher`.

Si l'étape change quelque chose qui doit rester (un filtre, une couleur…), réécrire aussi `sauter()` dans la recette : elle est appelée quand le joueur passe l'étape (appui long) ou l'arrête en cours, pour mettre directement l'état de fin.

Pour une condition spéciale (tel personnage, telle zone…), hériter de `ethin_interlude.gd` et réécrire `peut_jouer()`.

## Bon à savoir

- L'interlude se joue dans la scène de la vague qui suit, vague retenue.
- Une vague bonus se joue seule et une seule fois par partie, même après « Continuer ». Comme avec le Sablier, les effets « à la prochaine vague » des objets sont utilisés par la vague bonus.
- Après un Fade Out, l'écran reste couvert jusqu'à un Fade In ou la fin de l'interlude.
- Pour changer de lieu sans qu'on voie la caméra bouger : Fade Out, mouvement de caméra avec Seconds à 0, Fade In.
- Avec Freeze Game décoché, les effets qui dépendent du temps (régénération, jauges) avancent.
- Pendant les barres noires, l'interface du jeu (PV, matériaux, jauges des mods ajoutées au calque « UI ») est cachée. Elle revient dès qu'une étape n'a plus de barres (un boss, un puzzle) et à la fin.
- Plusieurs interludes avant la même vague se jouent à la suite, avec les barres du premier.
