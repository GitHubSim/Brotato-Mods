extends TextureButton

# =============================================================================
#  Bouton « démoniaque » réutilisable (Évolution, Annuler, Confirmer…).
#
#  Le CADRE est dessiné : 4 images, une par état (normal, survol, clic,
#  désactivé), rangées dans les cases Textures de l'Inspecteur. Le
#  TextureButton change d'image tout seul selon l'état.
#  Le MOT est un Label posé par-dessus, traduit par le jeu : il change avec
#  la langue sans redessiner le bouton.
#
#  Pour faire un autre bouton : instancier cette scène, changer Text Key
#  (une clé de translations/bk.csv) et la taille (Rect > Size).
# =============================================================================

# Clé de traduction du mot affiché (ex. ETHBK_EVOLUTION)
export(String) var text_key = "ETHBK_EVOLUTION" setget set_text_key
# Couleur du mot selon l'état du bouton (le contour noir vient de la police)
export(Color) var text_color = Color(0.98, 0.91, 0.84)
export(Color) var text_color_hover = Color(1.0, 0.97, 0.9)
export(Color) var text_color_pressed = Color(0.85, 0.78, 0.72)
export(Color) var text_color_disabled = Color(0.55, 0.53, 0.52)
# Coché : quand il est cliquable, le bouton pulse (s'éclaire et grossit un
# peu) pour attirer l'œil. Ex. Évolution, dès qu'on peut changer de stade.
export(bool) var pulse_when_enabled = false
# Durée d'un battement, en secondes
export(float, 0.3, 5.0) var pulse_seconds = 1.2

# Survolé (souris) ou sélectionné (clavier, manette) : le bouton grossit
# un peu, pour bien voir où on est. 1 = pas d'effet.
export(float, 1.0, 1.5) var hover_scale = 1.1

var _pulse_temps := 0.0
var _zoom := 1.0   # le grossissement du survol, qui glisse vers sa cible

onready var _label: Label = $Label


# On utilise modulate (tout le bouton, mot compris) et pas self_modulate,
# que la ligne du dessous remet à blanc à chaque image pour la coop.
# rect_scale grossit autour de rect_pivot_offset : on le met au centre.
# (Unity : transform.localScale d'un RectTransform, pivot au milieu.)
# rect_scale ne change pas la mise en page : les voisins ne bougent pas, le
# bouton déborde juste un peu par-dessus.
func _animer(delta: float) -> void:
	var actif = not disabled and is_visible_in_tree()
	# 1) Le survol : vers hover_scale, en douceur (un lerp à chaque image :
	#    on parcourt une part de l'écart restant, ça ralentit en arrivant)
	var survole = actif and (has_focus() or get_draw_mode() == DRAW_HOVER or get_draw_mode() == DRAW_HOVER_PRESSED)
	var cible = hover_scale if survole else 1.0
	_zoom = lerp(_zoom, cible, min(1.0, delta * 15.0))
	# 2) La pulsation : 0 -> 1 -> 0 en douceur, une fois par battement
	var f = 0.0
	if pulse_when_enabled and actif:
		_pulse_temps += delta
		f = 0.5 - 0.5 * cos(_pulse_temps / pulse_seconds * TAU)
	else:
		_pulse_temps = 0.0
	# Au-dessus de 1, la couleur éclaircit : un éclat chaud, un peu rouge
	modulate = Color(1.0 + 0.4 * f, 1.0 + 0.22 * f, 1.0 + 0.15 * f)
	rect_pivot_offset = rect_size / 2.0
	# Les deux se multiplient : survolé ET en train de pulser = un peu plus gros
	rect_scale = Vector2.ONE * _zoom * (1.0 + 0.05 * f)


func _ready() -> void:
	_maj_texte()
	# Après un changement de taille du bouton, le Label n'a sa nouvelle taille
	# qu'un peu plus tard : on attend (call_deferred) avant de mesurer
	var _e = connect("resized", self, "_ajuster_taille_texte_differe")


func set_text_key(valeur: String) -> void:
	text_key = valeur
	if is_inside_tree():
		_maj_texte()


func _maj_texte() -> void:
	show_text(tr(text_key))


# Affiche un texte libre à la place du mot traduit (ex. « 37 / 100 »).
# set_text_key(text_key) remet le mot traduit.
func show_text(texte: String) -> void:
	if _label == null:
		return
	_label.text = texte
	# Après la mise en page (la taille du Label n'est connue qu'ensuite)
	call_deferred("_ajuster_taille_texte")


func _ajuster_taille_texte_differe() -> void:
	call_deferred("_ajuster_taille_texte")


# Mot trop long pour le panneau (autre langue) : on rapetisse le Label
# autour de son centre, plutôt que de le laisser déborder.
func _ajuster_taille_texte() -> void:
	if _label == null:
		return
	_label.rect_scale = Vector2.ONE
	var police = _label.get_font("font")
	var largeur = police.get_string_size(_label.text).x
	var dispo = _label.rect_size.x
	if largeur > dispo and largeur > 0.0:
		var s = dispo / largeur
		_label.rect_pivot_offset = _label.rect_size / 2.0
		_label.rect_scale = Vector2(s, s)


# La couleur du mot suit l'état du bouton, comme le cadre.
# get_draw_mode() dit quel état le bouton est en train d'afficher.
# COOP : l'émulateur de focus du jeu (focus_emulator.gd) teinte le bouton
# sélectionné avec la couleur du joueur (self_modulate, mélangée à 70 %).
# Sur un bouton plat ça fait un contour coloré ; sur notre bouton dessiné,
# toute l'image vire au vert. On annule la teinte : la sélection reste
# visible grâce à l'image « survol », que l'émulateur met à la place de
# l'image normale.
func _process(delta: float) -> void:
	if self_modulate != Color.white:
		self_modulate = Color.white
	_animer(delta)
	match get_draw_mode():
		DRAW_DISABLED:
			_label.modulate = text_color_disabled
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			_label.modulate = text_color_pressed
		DRAW_HOVER:
			_label.modulate = text_color_hover
		_:
			_label.modulate = text_color_hover if has_focus() else text_color
