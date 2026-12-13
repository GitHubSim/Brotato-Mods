extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# =============================================================================
#  Couche « Image » : une grande image (la pleine lune du Loup-garou) qui
#  naît minuscule au centre, grandit jusqu'à presque remplir l'écran, puis
#  rapetisse jusqu'à disparaître.
#
#  La taille est donnée en part de la HAUTEUR DE L'ÉCRAN (0,9 = 90 %), pas en
#  pixels : elle reste la même quel que soit le zoom de la caméra.
#  « Peak » = le moment où elle est la plus grande, en part de la
#  cinématique (0,5 = au milieu : 1,5 s pour grandir et 1,5 s pour
#  rapetisser dans une cinématique de 3 s).
# =============================================================================

export(Texture) var image = null
export(float, 0.0, 1.0) var opacity = 0.5
export(float, 0.0, 2.0) var size_max = 0.9     # part de la hauteur de l'écran
export(float, 0.0, 1.0) var size_min = 0.0     # au début et à la fin
export(float, 0.0, 1.0) var peak = 0.5
# Tours sur elle-même pendant toute la cinématique (0 = immobile)
export(float) var turns = 0.0
# true = centrée sur l'écran ; false = centrée sur la patate
export(bool) var center_on_screen = true


func creer(ctx: Dictionary):
	var sprite = Sprite.new()
	sprite.texture = image
	sprite.z_index = z_index
	sprite.modulate.a = opacity
	sprite.scale = Vector2.ZERO
	sprite.position = _centre(ctx)
	return sprite


func mettre_a_jour(noeud, u: float, _temps: float, ctx: Dictionary) -> void:
	if image == null:
		return
	# 0 -> 1 jusqu'au sommet, puis 1 -> 0. ease(x, 0.4) : démarre vite et
	# ralentit en arrivant (comme un Tween « EASE_OUT »).
	var k = 0.0
	if u < peak:
		k = ease(u / max(peak, 0.001), 0.4)
	else:
		k = ease((1.0 - u) / max(1.0 - peak, 0.001), 0.4)
	var hauteur = lerp(size_min, size_max, k) * _hauteur_ecran(ctx)
	var echelle = hauteur / image.get_size().y
	noeud.scale = Vector2(echelle, echelle)
	noeud.rotation = u * turns * TAU
	noeud.position = _centre(ctx)


# Hauteur de l'écran en unités du monde (dépend du zoom de la caméra)
func _hauteur_ecran(ctx: Dictionary) -> float:
	var vue = ctx.lecteur.get_viewport()
	var zoom = vue.get_canvas_transform().get_scale().y
	return vue.get_visible_rect().size.y / max(zoom, 0.001)


func _centre(ctx: Dictionary) -> Vector2:
	if not center_on_screen:
		return ctx.centre
	var vue = ctx.lecteur.get_viewport()
	# Le centre de l'écran, ramené dans les coordonnées du monde
	return vue.get_canvas_transform().affine_inverse().xform(vue.get_visible_rect().size / 2.0)
