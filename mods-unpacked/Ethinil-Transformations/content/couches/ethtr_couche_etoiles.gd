extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# Couche « Étoiles » : des petites images réparties autour de la patate, qui
# apparaissent une à une et scintillent (les étoiles de la Magical Girl).
# Chaque étoile tire au hasard sa couleur dans la liste « couleurs ».

export(Texture) var texture = null
export(int) var count = 30
export(Array, Color) var colors = [Color(1, 1, 1)]
export(Vector2) var area = Vector2(900, 520)       # demi-largeur, demi-hauteur autour du centre
export(float) var size_min = 0.2
export(float) var size_max = 0.65
export(float) var speed_min = 4.0                # vitesse de scintillement
export(float) var speed_max = 9.0
export(float, 0.0, 1.0) var appear_min = 0.05  # moment où une étoile apparaît (0 à 1)
export(float, 0.0, 1.0) var appear_max = 0.6
export(float, 0.0, 1.0) var fall = 0.2


func creer(ctx: Dictionary):
	var groupe = Node2D.new()
	groupe.z_index = z_index
	if texture == null:
		return groupe
	var hasard = RandomNumberGenerator.new()
	hasard.randomize()
	var c: Vector2 = ctx.centre
	for i in count:
		var etoile = Sprite.new()
		etoile.texture = texture
		etoile.position = c + Vector2(hasard.randf_range(-area.x, area.x), hasard.randf_range(-area.y, area.y))
		if not colors.empty():
			etoile.modulate = colors[hasard.randi() % colors.size()]
		etoile.rotation = hasard.randf_range(-0.2, 0.2)
		etoile.scale = Vector2.ZERO
		# Les réglages propres à CETTE étoile sont rangés sur l'étoile elle-même
		# (set_meta), pas dans la ressource qui est partagée.
		etoile.set_meta("ethtr", [hasard.randf_range(size_min, size_max),
			hasard.randf_range(speed_min, speed_max), hasard.randf_range(0.0, TAU),
			hasard.randf_range(appear_min, appear_max)])
		groupe.add_child(etoile)
	return groupe


func mettre_a_jour(noeud, u: float, temps: float, _ctx: Dictionary) -> void:
	var sortie = enveloppe(u, 0.0, fall)
	for etoile in noeud.get_children():
		var e = etoile.get_meta("ethtr")
		var apparait = clamp((u - e[3]) / 0.08, 0.0, 1.0)
		var scintille = 0.55 + 0.45 * sin(e[2] + temps * e[1])
		var s = e[0] * scintille * apparait * sortie
		etoile.scale = Vector2(s, s)
