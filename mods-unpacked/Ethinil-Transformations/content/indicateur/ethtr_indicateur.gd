extends Resource

# =============================================================================
#  Indicateur (bibliothèque Transformations) : une petite image dans le HUD
#  qui montre où en est la transformation.
#
#  À poser dans la case « Indicator » de l'effet Transformation. Il lit la
#  progression() des déclencheurs :
#    - avant la forme : celle du « Trigger » (0 = loin, 1 = c'est parti) ;
#    - pendant la forme : celle du « Return Trigger » (pour une jauge qui se vide).
#
#  Deux façons d'afficher la progression (« Mode ») :
#    - IMAGES_PER_STEP : une image par cran (ex. les 4 phases de la lune).
#      Avec 4 images : 0-24 % = aucune image, 25-49 % = image 1, …,
#      100 % = image 4. Le « Background » reste affiché derrière, en transparence.
#    - FILL : UNE seule image qui se dévoile petit à petit (comme une
#      barre de vie), dans le sens choisi. « Background » = l'image vide derrière.
#    - SEGMENTS : un cadre décoré avec une rangée de cases qui s'allument,
#      un rond qui montre le visage du palier visé, un compteur à chiffres,
#      et une image d'alerte qui clignote (voir la section « Mode SEGMENTS »).
#      Toutes les positions sont en pixels DE L'IMAGE « Frame » : le tout est
#      ensuite réduit à « Size ».
#
#  Le dessin lui-même est fait par un nœud (ethtr_indicateur_noeud.gd). Un
#  moddeur qui veut un tout autre affichage hérite de ce script et remplace
#  creer_noeud() pour rendre SON nœud (il suffit qu'il ait init()).
# =============================================================================

enum Mode { IMAGES_PER_STEP, FILL, SEGMENTS }
enum WhileTransformed { NOTHING, PULSE, DRAINING_GAUGE, HIDE }
# Où le poser. Les 4 premiers suivent le HUD du jeu (ils se décalent tout
# seuls si le HUD grandit) ; « PV » = le bloc PV / XP / matériaux du joueur.
# En coop, chaque joueur a ce bloc dans SON coin d'écran (J1 haut-gauche,
# J2 haut-droite, J3 bas-gauche, J4 bas-droite) : l'indicateur suit le sien,
# en miroir vers l'intérieur de l'écran. C'est le choix sûr pour la coop.
enum Anchor { NEXT_TO_HP, BELOW_HP, RIGHT_OF_TIMER, BELOW_TIMER,
	TOP_LEFT, TOP_CENTER, TOP_RIGHT, BOTTOM_LEFT, BOTTOM_CENTER, BOTTOM_RIGHT,
	WITH_CRATES }
# Même ordre que les « Fill Mode » d'un TextureProgress de Godot
enum FillDirection { LEFT_TO_RIGHT, RIGHT_TO_LEFT, TOP_TO_BOTTOM, BOTTOM_TO_TOP, CLOCKWISE, COUNTER_CLOCKWISE }

# --- Quoi ? ----------------------------------------------------------------

export(Mode) var mode = Mode.IMAGES_PER_STEP

# Mode IMAGES_PER_STEP : les images, du 1er cran au dernier
export(Array, Texture) var images = []

# Mode FILL : l'image qui se dévoile, et dans quel sens
export(Texture) var fill_image = null
export(FillDirection) var fill_direction = FillDirection.LEFT_TO_RIGHT
# 0 = remplissage continu ; 4 = se remplit par quarts (0, 25, 50, 75, 100 %)
export(int, 0, 100) var fill_steps = 0

# Image affichée derrière, en transparence (vide = pas de fond)
export(Texture) var background = null
export(float, 0.0, 1.0) var background_opacity = 0.05

# --- Mode SEGMENTS ---------------------------------------------------------

# Le cadre, avec ses cases éteintes dessinées dedans
export(Texture) var frame = null
# Une case ALLUMÉE en blanc (le jeu la teinte) et, par-dessus, ses reflets
# (jamais teintés : le blanc reste blanc)
export(Texture) var segment_image = null
export(Texture) var segment_shine = null
export(int, 1, 100) var segment_count = 20
# Coin haut-gauche de la 1re case, et décalage d'une case à la suivante
export(Vector2) var segment_position = Vector2(0, 0)
export(Vector2) var segment_step = Vector2(10, 0)
# Couleurs des cases selon leur place (début -> fin). Vide = couleur du
# palier visé (case « Color » du palier).
export(Gradient) var segment_gradient = null

# --- Cases DESSINÉES (au lieu du cadre + case blanche teintée) ----------
# Si « Segment Images » n'est pas vide, chaque case a ses propres images,
# affichées TELLES QUELLES (pas teintées) :
#   - « Segment Empty Images » : la case vide, toujours affichée dessous ;
#   - « Segment Images » : la case pleine, par-dessus.
# Case 1 = 1re image, case 2 = 2e image… S'il y a plus de cases que
# d'images, on recommence au début. Vide/plein vont par paires : la 3e
# image vide doit avoir la même forme que la 3e image pleine.
# Le cadre (« Frame ») devient facultatif : chaque image peut porter son
# propre contour, les contours voisins se rejoignent (« Segment Step »).
# Sans cadre, « Size » donne la HAUTEUR à l'écran (« Size.y ») ; la largeur
# suit le nombre de cases, sans dépasser « Size.x ».
# Exemple : la jauge de rage du Berserker (5 blocs dessinés, plus 3 miroirs).
export(Array, Texture) var segment_images = []
export(Array, Texture) var segment_empty_images = []
# Facultatif : nombre de cases qui dépend d'une stat du joueur (une
# ressource « Valeur selon une stat », ethtr_duree_selon_stat.gd, arrondie
# au nombre entier). Relu à chaque image. Vide = « Segment Count ».
export(Resource) var segment_count_by_stat = null
# true = la case en cours se remplit de bas en haut (on voit la jauge
# avancer entre deux cases) ; false = une case s'allume d'un coup.
export(bool) var segment_partial_fill = true
# Pendant ces paliers (leur « Tier Name », ex. « fatigue »), les cases
# pleines sont assombries par « Dim Color » (multipliées par cette couleur).
export(Array, String) var dim_during_tiers = []
export(Color) var dim_color = Color(0.45, 0.42, 0.45, 1)

# Le rond : l'image n° « Icon Face Rank » du visage du palier visé
export(bool) var show_icon = true
export(Vector2) var icon_center = Vector2(0, 0)
export(float) var icon_size = 64.0
export(int) var icon_face_rank = 0
# Recadre l'image sur sa partie visible avant de l'agrandir (les images de
# visage font 200x200 avec beaucoup de vide autour : sans ça, elles
# paraissent minuscules et décentrées dans le rond)
export(bool) var icon_trim = true

# Le compteur : une valeur par palier atteint (palier 0, 1, 2…). Entre deux
# paliers, il suit la jauge. Vide = pas de compteur.
export(Array, int) var counter_values = []
# Planche de 11 chiffres côte à côte : 0 à 9, puis le chiffre « éteint »
# affiché sous chaque case (laisser la 11e case vide si on n'en veut pas)
export(Texture) var counter_digits = null
export(int, 1, 10) var counter_digit_count = 4
export(Vector2) var counter_position = Vector2(0, 0)
export(float) var counter_spacing = 30.0
# Quand le dernier palier est atteint : le nombre clignote « Max Blink
# Time » secondes, puis disparaît et « Max Image » s'affiche (ex. écran
# fissuré). Vide = le nombre reste affiché.
export(Texture) var max_image = null
export(float) var max_blink_time = 1.2

# Alerte (alerte() du déclencheur, ex. trop près d'un mur) : cette image,
# de la taille du cadre, clignote par-dessus
export(Texture) var alert_image = null
export(float) var alert_blink_speed = 2.0
# Un son à chaque clignotement (vide = silence), et son volume en dB
# (joué par le SoundManager du jeu : suit le volume « Effets » du joueur)
export(AudioStream) var alert_sound = null
export(float) var alert_sound_volume = -8.0

# --- Où ? ------------------------------------------------------------------

# Taille à l'écran, en pixels (l'image est étirée pour y tenir)
export(Vector2) var size = Vector2(72, 72)
# Le point de départ (voir « enum Anchor » plus haut)
#   WITH_CRATES : en 1re ligne de la zone des caisses et améliorations
#   à traiter de CE joueur, comme si c'était la 1re caisse ramassée. Le jeu
#   range lui-même cette zone (solo : en haut à droite ; coop : près du coin
#   de chaque joueur) : c'est le plus simple quand plusieurs joueurs peuvent
#   se transformer. (« Gap », « Offset » et « Coop Offset » n'y servent pas.)
#   Attention : en solo, le coin TOP_RIGHT est celui des caisses et des
#   améliorations à traiter ; en coop, les 4 coins sont les HUD des joueurs.
export(Anchor) var anchor = Anchor.NEXT_TO_HP
# Espace entre l'indicateur et ce qu'il longe (PV, chrono, bord d'écran)
export(float) var gap = 12.0
# Décalage en plus, pour ajuster à la main
export(Vector2) var offset = Vector2(0, 0)
# En coop, pour les ancrages qui ne suivent PAS les PV (chrono, bords
# d'écran) : chaque joueur suivant est décalé d'autant
export(Vector2) var coop_offset = Vector2(84, 0)

# --- Pendant la forme --------------------------------------------------------

#   NOTHING : l'indicateur reste comme il était (plein)
#   PULSE : il grossit et rétrécit doucement
#   DRAINING_GAUGE : il suit le « Return Trigger » et se vide jusqu'au retour
#   HIDE : il disparaît pendant la forme
export(WhileTransformed) var while_transformed = WhileTransformed.PULSE
# PULSE : de combien il grossit (0,2 = +20 %) et combien de fois par seconde
export(float, 0.0, 1.0) var pulse_amplitude = 0.2
export(float, 0.0, 10.0) var pulse_speed = 1.5
# Teinte pendant la forme (blanc = aucune)
export(Color) var transformed_tint = Color(1, 1, 1, 1)
# Transformation à paliers : la jauge prend la couleur du palier vers lequel
# on va (case « Color » du palier). Mieux avec une image blanche.
export(bool) var tint_with_tier_color = true

const NOEUD = preload("res://mods-unpacked/Ethinil-Transformations/content/indicateur/ethtr_indicateur_noeud.gd")
const NOEUD_SEGMENTS = preload("res://mods-unpacked/Ethinil-Transformations/content/indicateur/ethtr_indicateur_segments_noeud.gd")


# Crée le nœud qui dessine l'indicateur. Le moteur l'ajoute au HUD puis
# appelle init(main, player_index, indicateur).
func creer_noeud() -> Control:
	if mode == Mode.SEGMENTS:
		return NOEUD_SEGMENTS.new()
	return NOEUD.new()
