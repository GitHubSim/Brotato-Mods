extends Control

# =============================================================================
#  Le nœud qui DESSINE un indicateur (voir ethtr_indicateur.gd pour les
#  réglages). Créé par le moteur au début de chaque vague, dans le calque UI
#  de la scène de combat (il disparaît donc avec elle).
#
#  À chaque image, il demande au moteur où en est la patate :
#      main.ethtr_progression(player_index)  -> 0..1, ou -1
#      main.ethtr_est_transforme(player_index)
#
#  Unity : un petit composant UI (Image + script) posé dans le Canvas.
# =============================================================================

var _main = null
var _player_index: int = 0
var _reglages = null

# Le contenu, centré dans _pivot (pour que le pulse grossisse depuis le milieu)
var _pivot: Control
var _fond: TextureRect
var _image: TextureRect          # mode IMAGES_PER_STEP
var _jauge: TextureProgress      # mode FILL
var _horloge: float = 0.0
# Ordre de création dans la vague (pour ranger les indicateurs qui partagent
# un emplacement : le 1er créé est le plus près de ce qu'il longe)
var _rang: int = 0

# Les numéros des choix de ethtr_indicateur.gd (mêmes valeurs que ses enums)
const FILL = 1                                   # Mode
const PULSE = 1
const DRAINING_GAUGE = 2
const HIDE = 3      # WhileTransformed (0 = NOTHING)


func init(main, player_index: int, reglages) -> void:
	_main = main
	_player_index = player_index
	_reglages = reglages
	# Un compteur rangé sur la scène de combat (recréée à chaque vague)
	_rang = main.get_meta("ethtr_compteur_indicateurs") if main.has_meta("ethtr_compteur_indicateurs") else 0
	main.set_meta("ethtr_compteur_indicateurs", _rang + 1)
	add_to_group("ethtr_indicateurs")


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_placer()

	_pivot = Control.new()
	_pivot.mouse_filter = MOUSE_FILTER_IGNORE
	_pivot.rect_size = _reglages.size
	_pivot.rect_pivot_offset = _reglages.size / 2.0
	add_child(_pivot)

	if _reglages.background != null:
		_fond = _nouvelle_image(_reglages.background)
		_fond.modulate.a = _reglages.background_opacity

	if _reglages.mode == FILL:
		_jauge = TextureProgress.new()
		_jauge.mouse_filter = MOUSE_FILTER_IGNORE
		_jauge.texture_progress = _reglages.fill_image
		_jauge.fill_mode = _reglages.fill_direction
		# L'image garde sa vraie taille : on met le nœud à l'échelle de « Size »
		var tex = _reglages.fill_image
		if tex != null:
			_jauge.rect_scale = _reglages.size / tex.get_size()
		_jauge.min_value = 0.0
		_jauge.max_value = 1.0
		_jauge.step = 0.0
		_pivot.add_child(_jauge)
	else:
		_image = _nouvelle_image(null)


func _nouvelle_image(texture) -> TextureRect:
	var t = TextureRect.new()
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.texture = texture
	t.expand = true
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.rect_size = _reglages.size
	_pivot.add_child(t)
	return t


# Les numéros de l'enum Anchor de ethtr_indicateur.gd
const NEXT_TO_HP = 0
const BELOW_HP = 1
const RIGHT_OF_TIMER = 2
const BELOW_TIMER = 3
const MARGE_ECRAN = 24.0   # la marge du HUD du jeu
const WITH_CRATES = 10


# Appelé par le moteur (après init) : se range au bon endroit de l'écran.
func ajouter_a_la_scene() -> void:
	if _reglages.anchor != WITH_CRATES:
		# Dans le calque UI, juste après le HUD : il ne bouge pas avec la
		# caméra, et les menus (pause, améliorations) passent par-dessus.
		_main.get_node("UI").add_child_below_node(_main._hud, self)
		return

	# La zone « à traiter » de ce joueur : un Control qui contient une
	# VBoxContainer (1re ligne : améliorations, 2e : caisses).
	var area = _main._things_to_process_player_containers[_player_index]
	var colonne = area.get_node("VBoxContainer")
	# Notre ligne à nous, tout en haut, alignée comme les caisses
	# (à droite en solo). Un BoxContainer place ses enfants tout seul.
	var ligne = HBoxContainer.new()
	ligne.mouse_filter = MOUSE_FILTER_IGNORE
	ligne.alignment = area.upgrades.alignment
	# Une marge autour : la zone coupe ce qui dépasse, et le pulse grossit
	var marge = MarginContainer.new()
	marge.mouse_filter = MOUSE_FILTER_IGNORE
	var m = int(ceil(_reglages.size.x * _reglages.pulse_amplitude / 2.0)) + 2
	for cote in ["left", "right", "top", "bottom"]:
		marge.add_constant_override("margin_" + cote, m)
	rect_min_size = _reglages.size
	ligne.add_child(marge)
	marge.add_child(self)
	colonne.add_child(ligne)
	colonne.move_child(ligne, 0)


# Recalculé à chaque image : le HUD du jeu change de taille en cours de
# vague (bonus de matériaux, ligne d'FPS…).
func _placer() -> void:
	if _reglages.anchor == WITH_CRATES:
		return  # c'est la boîte des caisses qui nous place
	var t: Vector2 = _reglages.size
	var e: float = _reglages.gap
	var a: int = _reglages.anchor
	var pos = Vector2.ZERO
	# Sens « vers l'extérieur » de cet emplacement : c'est dans ce sens qu'un
	# 2e indicateur au même endroit se range après le 1er
	var sens = Vector2.ZERO

	if a == NEXT_TO_HP or a == BELOW_HP:
		# Le bloc PV/XP/matériaux de CE joueur (LifeContainerP1…P4)
		var bloc = _main.get_node_or_null("%LifeContainerP" + str(_player_index + 1))
		if bloc == null:
			return
		var r: Rect2 = bloc.get_global_rect()
		var ecran = get_viewport_rect().size
		var a_droite = (r.position.x + r.size.x / 2.0) > ecran.x / 2.0   # J2, J4
		var en_bas = (r.position.y + r.size.y / 2.0) > ecran.y / 2.0     # J3, J4
		if a == NEXT_TO_HP:
			pos.x = r.position.x - e - t.x if a_droite else r.end.x + e
			pos.y = r.end.y - t.y if en_bas else r.position.y
			sens = Vector2(-1, 0) if a_droite else Vector2(1, 0)
		else:
			pos.x = r.end.x - t.x if a_droite else r.position.x
			pos.y = r.position.y - e - t.y if en_bas else r.end.y + e
			sens = Vector2(0, -1) if en_bas else Vector2(0, 1)
	elif a == RIGHT_OF_TIMER or a == BELOW_TIMER:
		var chrono: Rect2 = _main._wave_timer_label.get_global_rect()
		if a == RIGHT_OF_TIMER:
			pos = Vector2(chrono.end.x + e, (chrono.position.y + chrono.size.y / 2.0) - t.y / 2.0)
			sens = Vector2(1, 0)
		else:
			pos = Vector2((chrono.position.x + chrono.size.x / 2.0) - t.x / 2.0, chrono.end.y + e)
			sens = Vector2(0, 1)
		pos += _reglages.coop_offset * _player_index
	else:
		# Bords d'écran : 4 = TOP_LEFT … 9 = BOTTOM_RIGHT
		var ecran = get_viewport_rect().size
		var col = (a - 4) % 3      # 0 gauche, 1 centre, 2 droite
		var ligne = (a - 4) / 3    # 0 haut, 1 bas
		pos.x = [MARGE_ECRAN, (ecran.x - t.x) / 2.0, ecran.x - MARGE_ECRAN - t.x][col]
		pos.y = MARGE_ECRAN if ligne == 0 else ecran.y - MARGE_ECRAN - t.y
		pos += _reglages.coop_offset * _player_index
		sens = Vector2(0, 1) if ligne == 0 else Vector2(0, -1)

	rect_position = pos + sens * _place_prise_avant(a, sens) + _reglages.offset
	rect_size = t


# Un indicateur fait maison peut se cacher pour de bon (ex. la jauge d'âmes
# du Berserker, qui disparaît quand la hache est apaisée) : il remplace
# cette fonction. Masqué, il ne s'affiche plus et ne prend plus de place
# dans le rangement (les indicateurs suivants remontent).
func est_masque() -> bool:
	return false


# Place déjà prise, dans le sens « sens », par les indicateurs de CE joueur
# créés avant nous au même emplacement : leur taille + leur écart (Gap).
# Ex. deux indicateurs sous les PV : le 2e se pose sous le 1er.
# (WITH_CRATES n'en a pas besoin : chaque indicateur y a sa propre ligne.)
func _place_prise_avant(a: int, sens: Vector2) -> float:
	var total = 0.0
	for autre in get_tree().get_nodes_in_group("ethtr_indicateurs"):
		if autre == self or not is_instance_valid(autre) or autre._reglages == null:
			continue
		if autre._player_index != _player_index or autre._rang >= _rang:
			continue
		if autre._reglages.anchor != a:
			continue
		# Un indicateur masqué ne prend pas de place : les suivants remontent
		if autre.est_masque():
			continue
		var s: Vector2 = autre._reglages.size
		total += abs(sens.x) * s.x + abs(sens.y) * s.y + _reglages.gap
	return total


func _process(delta: float) -> void:
	if _main == null or not is_instance_valid(_main):
		return
	# Comme le chrono : on cache l'indicateur quand la vague est finie
	visible = _main._wave_timer_label.visible and not est_masque()
	_placer()

	var transforme = _main.ethtr_est_transforme(_player_index)
	var p = _main.ethtr_progression(_player_index)
	var echelle = 1.0
	modulate = Color(1, 1, 1, 1)
	# Paliers : l'indicateur montre la jauge du palier suivant, teintée de la
	# couleur de ce palier (« Tint With Tier Color »). Sur un palier qu'on va
	# QUITTER (Return Trigger, ex. la Rage du Berserker), il suit « While
	# Transformed » (ex. une jauge qui se vide), teintée du palier actuel.
	var paliers = _main.has_method("ethtr_a_paliers") and _main.ethtr_a_paliers(_player_index)
	if paliers:
		transforme = _main.has_method("ethtr_palier_a_quitter") and _main.ethtr_palier_a_quitter(_player_index)
		if _reglages.tint_with_tier_color:
			var c = _main.ethtr_couleur_jauge(_player_index)
			if c.a > 0.0:
				modulate = Color(c.r, c.g, c.b, 1.0)

	if transforme:
		if not paliers:
			modulate = _reglages.transformed_tint
		var choix = _reglages.while_transformed
		if choix == PULSE:
			p = 1.0
			_horloge += delta
			echelle = 1.0 + _reglages.pulse_amplitude * (0.5 - 0.5 * cos(_horloge * TAU * _reglages.pulse_speed))
		elif choix == DRAINING_GAUGE:
			# progression du Retour : 0 = début de forme, 1 = fin -> on inverse
			p = 1.0 - p if p >= 0.0 else 1.0
		elif choix == HIDE:
			visible = false
		else:  # NOTHING
			p = 1.0
	else:
		_horloge = 0.0

	_pivot.rect_scale = Vector2(echelle, echelle)
	afficher(clamp(p, 0.0, 1.0))


# Montre la progression p (0..1). Un script qui hérite peut la remplacer.
func afficher(p: float) -> void:
	if _jauge != null:
		var n = _reglages.fill_steps
		_jauge.value = floor(p * n + 0.0001) / n if n > 0 else p
	elif _image != null:
		var nb = _reglages.images.size()
		var cran = int(floor(p * nb + 0.0001))  # 0 = aucune image
		_image.texture = _reglages.images[cran - 1] if cran > 0 else null
