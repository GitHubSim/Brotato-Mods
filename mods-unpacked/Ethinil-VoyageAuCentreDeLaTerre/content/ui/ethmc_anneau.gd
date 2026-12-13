extends TextureButton

# =============================================================================
#  UN ANNEAU de la fenêtre du mecha : une pièce (blindage, cockpit…).
#
#  Tout est DESSINÉ en code dans _draw() (pas d'image) :
#   - un disque sombre, avec l'icône de la pièce au centre ;
#   - autour, 8 segments (un par point de réparation, POINTS_PAR_PIECE) :
#     gris = pas encore réparé, jaune = réparé, tout vert = pièce finie ;
#   - un liseré blanc quand on le survole (souris) ou le sélectionne (manette).
#  Sous l'anneau : « 3 / 8 ».
#
#  Unity : c'est comme dessiner avec GL / Handles dans OnGUI. En Godot, on
#  écrit _draw() et on appelle update() quand il faut redessiner (Godot ne
#  redessine pas tout seul à chaque image : il garde le dessin en mémoire).
#
#  La fenêtre (ethmc_fenetre_mecha.gd) écoute les signaux du jeu
#  « mouse_entered » / « focus_entered » de l'anneau pour afficher la fiche
#  de la pièce.
#
#  POURQUOI UN TextureButton (un bouton à images) SANS IMAGES : en coop,
#  chaque manette est gérée par un « émulateur de focus » du jeu, qui
#  n'appuie que sur de VRAIS boutons (BaseButton). Un simple Control ne
#  recevait jamais le A du joueur 2. Le TextureButton ne dessine rien tout
#  seul (pas d'image), on garde donc notre propre dessin (_draw).
#  En coop, le jeu ne donne pas le vrai focus au contrôle : il envoie
#  seulement les signaux focus_entered / focus_exited. On retient donc
#  nous-mêmes si l'anneau est sélectionné (_selectionne).
# =============================================================================

# Clic (souris) ou A / Entrée (manette, clavier) sur l'anneau
signal presse(anneau)

const RAYON = 40.0            # rayon extérieur des segments
const EPAISSEUR = 7.0         # épaisseur des segments
const ECART_DEGRES = 6.0      # vide entre deux segments
const TAILLE_ICONE = 46.0
# Police du « 3 / 8 » (une police du jeu, avec contour noir)
const POLICE = preload("res://resources/fonts/actual/base/font_26_outline.tres")

const COULEUR_FOND = Color(0.11, 0.11, 0.13, 0.95)
const COULEUR_VIDE = Color(0.35, 0.35, 0.38)
const COULEUR_REPARE = Color(1, 0.8, 0.15)        # jaune « mecha » du mod
const COULEUR_FINI = Color(0.35, 0.9, 0.35)
const COULEUR_SELECTION = Color(1, 1, 1, 0.9)

var piece: int = 0
var valeur: int = 0           # points de réparation de la pièce
var maximum: int = 8
var icone: Texture = null

var _survole = false
var _selectionne = false   # sélectionné à la manette / au clavier
# Pièce visée par « Rafistoler » : un liseré jaune reste autour de l'anneau
# même quand on va sur le bouton (on sait toujours ce qu'on va réparer)
var choisi: bool = false setget set_choisi


func set_choisi(valeur: bool) -> void:
	choisi = valeur
	update()


func _init() -> void:
	# Taille réservée : l'anneau + la ligne « 3 / 8 » en dessous
	rect_min_size = Vector2(RAYON * 2 + 8, RAYON * 2 + 34)
	rect_size = rect_min_size
	# FOCUS_ALL : on peut le sélectionner à la manette (flèches)
	focus_mode = FOCUS_ALL
	mouse_filter = MOUSE_FILTER_STOP
	var _e = connect("mouse_entered", self, "_changer_survol", [true])
	_e = connect("mouse_exited", self, "_changer_survol", [false])
	_e = connect("focus_entered", self, "_changer_selection", [true])
	_e = connect("focus_exited", self, "_changer_selection", [false])
	# Clic, A / Entrée (solo) ou A de l'émulateur (coop) : le signal
	# « pressed » de tout bouton du jeu
	_e = connect("pressed", self, "_on_pressed")


func _on_pressed() -> void:
	emit_signal("presse", self)


func _changer_selection(oui: bool) -> void:
	_selectionne = oui
	update()


func regler(p_piece: int, p_valeur: int, p_maximum: int, p_icone: Texture) -> void:
	piece = p_piece
	valeur = p_valeur
	maximum = p_maximum
	icone = p_icone
	update()


# Centre de l'anneau, dans le repère de l'anneau
func centre() -> Vector2:
	return Vector2(rect_size.x / 2.0, RAYON + 4)


func _changer_survol(oui: bool) -> void:
	_survole = oui
	update()


func _draw() -> void:
	var c = centre()
	var fini = valeur >= maximum

	# Le disque du fond
	draw_circle(c, RAYON + 3, COULEUR_FOND)

	# Les segments : draw_arc(centre, rayon, angle début, angle fin, nb de
	# points, couleur, épaisseur). Les angles sont en RADIANS et partent de
	# la droite ; -90° = en haut. On tourne dans le sens des aiguilles.
	var pas = 360.0 / maximum
	for i in maximum:
		var debut = deg2rad(-90.0 + i * pas + ECART_DEGRES / 2.0)
		var fin = deg2rad(-90.0 + (i + 1) * pas - ECART_DEGRES / 2.0)
		var couleur = COULEUR_VIDE
		if fini:
			couleur = COULEUR_FINI
		elif i < valeur:
			couleur = COULEUR_REPARE
		draw_arc(c, RAYON - EPAISSEUR / 2.0, debut, fin, 12, couleur, EPAISSEUR, true)

	# Liseré jaune : la pièce visée par « Rafistoler »
	if choisi:
		draw_arc(c, RAYON + 8, 0, TAU, 48, COULEUR_REPARE, 3.0, true)
	# Liseré de sélection (souris ou manette)
	if _survole or _selectionne or has_focus():
		draw_arc(c, RAYON + 4, 0, TAU, 48, COULEUR_SELECTION, 2.0, true)

	# L'icône au centre (grisée tant que la pièce n'a aucun point)
	if icone != null:
		var taille = Vector2(TAILLE_ICONE, TAILLE_ICONE)
		var teinte = Color.white if valeur > 0 else Color(0.6, 0.6, 0.6)
		draw_texture_rect(icone, Rect2(c - taille / 2.0, taille), false, teinte)

	# Pièce finie : une pastille verte avec un « V » blanc, en haut à droite
	if fini:
		var pastille = c + Vector2(RAYON * 0.72, -RAYON * 0.72)
		draw_circle(pastille, 12.0, Color(0, 0, 0, 0.7))
		draw_circle(pastille, 10.0, COULEUR_FINI)
		var v = PoolVector2Array([pastille + Vector2(-5, 0), pastille + Vector2(-1, 4), pastille + Vector2(5, -4)])
		draw_polyline(v, Color.white, 2.5, true)

	# « 3 / 8 » sous l'anneau, centré.
	var police = POLICE
	var texte = "%d / %d" % [valeur, maximum]
	var largeur = police.get_string_size(texte).x
	var couleur_texte = COULEUR_FINI if fini else Color.white
	draw_string(police, Vector2(c.x - largeur / 2.0, c.y + RAYON + 8 + police.get_ascent()), texte, couleur_texte)
