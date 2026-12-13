extends "res://mods-unpacked/Ethinil-Transformations/content/animations/ethtr_animation.gd"

# =============================================================================
#  Animation « Image par image » : pendant la cinématique, la patate est
#  remplacée par une suite de dessins (une planche, comme un dessin animé).
#
#  La planche (« Sheet ») : toutes les images côte à côte, sur « Columns »
#  colonnes et « Rows » lignes, chacune à la taille de la patate du jeu
#  (150 × 150, la patate au centre). Unity : un sprite sheet + Animator.
#
#  « Sequence » : l'ordre de lecture, en numéros d'image (1 = la 1re). Vide =
#  toutes les images dans l'ordre. On peut repasser par une image :
#  1,2,…,9,10,11,10,9.
#  « Weights » : la durée relative de chaque pas de la séquence (vide = tous
#  pareils). 3 = trois fois plus long qu'un pas à 1.
#  « Start At » / « End At » : la part de la cinématique occupée par l'animation.
#
#  Pendant l'animation, le corps est caché, et avec lui les calques
#  d'apparence (visage, objets), qui sont ses enfants dans la scène du joueur
#  (Animation/Sprite). L'ombre et les petites jambes restent. Tout revient
#  à la fin.
#  Conseil : 1re image = la patate avant, dernière = la patate après, pour que
#  rien ne « saute » au début et à la fin.
# =============================================================================

export(Texture) var sheet = null
export(int, 1, 64) var columns = 1
export(int, 1, 64) var rows = 1
export(Array, int) var sequence = []
export(Array, float) var weights = []
export(float, 0.0, 1.0) var start_at = 0.0
export(float, 0.0, 1.0) var end_at = 1.0
# Taille d'affichage (1 = images de 150 px, comme les calques du jeu)
export(float) var frame_scale = 1.0
export(Vector2) var frame_offset = Vector2.ZERO
# Cacher le corps et les calques pendant l'animation
export(bool) var hide_potato = true

const NOM_SPRITE = "EthtrImages"
const META_CACHES = "ethtr_images_caches"


func preparer(anim: Node2D, _tween: Tween, _ctx: Dictionary) -> void:
	if sheet == null:
		return
	var s = Sprite.new()
	s.name = NOM_SPRITE
	s.texture = sheet
	s.hframes = columns
	s.vframes = rows
	s.scale = Vector2(frame_scale, frame_scale)
	s.position = frame_offset
	s.visible = false
	anim.add_child(s)
	_afficher(anim, s, 0.0)


func mettre_a_jour(anim: Node2D, u: float, _ctx: Dictionary) -> void:
	var s = anim.get_node_or_null(NOM_SPRITE)
	if s != null:
		_afficher(anim, s, u)


func finir(anim: Node2D, _ctx: Dictionary) -> void:
	var s = anim.get_node_or_null(NOM_SPRITE)
	if s != null:
		s.queue_free()
	_montrer_patate(anim)


# Montre l'image qui correspond au moment u de la cinématique
func _afficher(anim: Node2D, s: Sprite, u: float) -> void:
	var actif = u >= start_at and u <= end_at
	s.visible = actif
	if actif:
		_cacher_patate(anim, s)
	else:
		_montrer_patate(anim)
		return
	var seq = sequence
	if seq.empty():
		seq = range(1, columns * rows + 1)
	var p = clamp((u - start_at) / max(end_at - start_at, 0.0001), 0.0, 1.0)
	# Trouve le pas de la séquence, en tenant compte des durées relatives
	var total = 0.0
	for i in seq.size():
		total += _poids(i)
	var cumul = 0.0
	var pas = seq.size() - 1
	for i in seq.size():
		cumul += _poids(i)
		if p * total < cumul:
			pas = i
			break
	s.frame = int(clamp(seq[pas] - 1, 0, columns * rows - 1))


func _poids(i: int) -> float:
	return float(weights[i]) if i < weights.size() and weights[i] > 0 else 1.0


# Cache le corps et les calques (pas l'ombre, ni les jambes, ni notre sprite).
# On note ce qu'on a caché, pour remettre exactement pareil.
func _cacher_patate(anim: Node2D, s: Sprite) -> void:
	if not hide_potato or anim.has_meta(META_CACHES):
		return
	var caches = []
	for enfant in anim.get_children():
		if enfant == s or not enfant is Sprite:
			continue
		if enfant.name == "Shadow" or not enfant.visible:
			continue
		enfant.visible = false
		caches.append(enfant)
	anim.set_meta(META_CACHES, caches)


func _montrer_patate(anim: Node2D) -> void:
	if not anim.has_meta(META_CACHES):
		return
	for enfant in anim.get_meta(META_CACHES):
		if is_instance_valid(enfant):
			enfant.visible = true
	anim.remove_meta(META_CACHES)
