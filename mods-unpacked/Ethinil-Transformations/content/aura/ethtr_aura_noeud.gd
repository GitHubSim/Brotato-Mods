extends Node2D

# =============================================================================
#  Une couche d'aura (derrière OU devant la patate) : un Sprite animé par
#  image de la liste, teinté ou non. Réglages : ethtr_aura.gd.
#
#  C'est un Node2D (pas un Sprite) : les animations de Transformations qui
#  cachent les Sprites de la patate ne la cachent donc pas par erreur.
# =============================================================================

var _main
var _player_index: int
var _reglages
var _sprites = []          # [Sprite, teinté ?]
var _contours = []         # une copie de chaque image teintée, derrière (contour)
var _temps: float = 0.0
var _force: float = 0.0    # 0 = éteinte, 1 = allumée (fondu)


# avec_contour : seulement pour la couche DERRIÈRE (un contour devant
# recouvrirait la patate)
func init(main, player_index: int, reglages, images: Array, avec_contour: bool = false) -> void:
	_main = main
	_player_index = player_index
	_reglages = reglages
	# D'abord les contours (ajoutés en premier = dessinés derrière tout le reste)
	for paire in images:
		if not avec_contour or paire[0] == null or not paire[1]:
			continue
		var c = Sprite.new()
		c.texture = paire[0]
		c.hframes = reglages.frames
		c.offset = reglages.offset
		c.visible = false
		add_child(c)
		_contours.append(c)
	for paire in images:
		if paire[0] == null:
			continue
		var s = Sprite.new()
		s.texture = paire[0]
		s.hframes = reglages.frames       # planche : « Frames » images côte à côte
		s.offset = reglages.offset
		add_child(s)
		_sprites.append([s, paire[1]])
	visible = false


func _process(delta: float) -> void:
	var r = _reglages
	var allumee = r.visible_when == 1 or _main.ethtr_en_charge(_player_index)
	_force = move_toward(_force, 1.0 if allumee else 0.0, delta * r.fade_speed)

	var intensite = _force
	if r.grow_with_gauge:
		intensite *= lerp(r.min_intensity, 1.0, _main.ethtr_progression(_player_index))
	visible = intensite > 0.01
	if not visible:
		return

	_temps += delta
	var alpha = intensite * r.opacity
	var image = int(_temps * r.fps) % r.frames
	var c = r.couleur(_main, _player_index)
	var k = r.size * r.taille_palier(_main, _player_index) * lerp(r.min_scale, 1.0, intensite)
	scale = Vector2(k, k)
	for paire in _sprites:
		paire[0].frame = image
		if paire[1]:
			paire[0].modulate = Color(c.r, c.g, c.b, alpha)
		else:
			paire[0].modulate = Color(1, 1, 1, alpha)

	# Contour : même image, un peu plus grande, dans la couleur du contour
	var ct = r.contour(_main, _player_index)
	var couleur_contour: Color = ct[0]
	for s in _contours:
		s.visible = couleur_contour.a > 0.0
		if s.visible:
			s.frame = image
			s.scale = Vector2(ct[1], ct[1])
			# Le décalage est grossi avec l'image : on le compense pour que le
			# contour reste centré sur l'aura
			s.position = r.offset * (1.0 - ct[1])
			s.modulate = Color(couleur_contour.r, couleur_contour.g, couleur_contour.b, couleur_contour.a * alpha)
