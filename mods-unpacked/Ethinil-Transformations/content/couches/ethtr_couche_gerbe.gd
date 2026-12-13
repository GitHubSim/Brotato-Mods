extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# Couche « Gerbe » : à la bascule, une explosion de particules part de
# chaque patate transformée (les étincelles de la Magical Girl).
#
# CPUParticles2D = un émetteur de particules calculé par le processeur :
#   one_shot + explosiveness 1 -> toutes les particules partent d'un coup ;
#   spread 180 -> dans toutes les directions ; damping -> elles freinent ;
#   courbe de taille -> elles grossissent vite puis rétrécissent ;
#   variation de teinte -> chaque particule a une teinte un peu différente ;
#   mélange additif -> elles « brillent » au lieu de se superposer.
# L'émetteur est rangé dans la scène de combat (pas dans la cinématique) pour
# que la gerbe finisse sa course même après la reprise du jeu.

export(Texture) var texture = null
export(int) var count_long = 40
export(int) var count_short = 24
export(float) var lifetime = 1.3
export(float) var speed = 420.0
export(float) var damping = 380.0
export(float) var size = 0.55
export(Color) var color_start = Color(1, 1, 1, 1)
export(Color) var color_middle = Color(1, 0.8, 0.95, 1)
export(Color) var color_end = Color(1, 0.6, 0.85, 0)
export(float, 0.0, 1.0) var hue_variation = 0.12
export(bool) var additive = true


func _init() -> void:
	# Par défaut, la gerbe passe DEVANT la patate (qui est à 100)
	z_index = 101


func switch_point(_noeud, ctx: Dictionary) -> void:
	for joueur in ctx.joueurs:
		if is_instance_valid(joueur):
			_exploser(joueur.global_position, ctx)


func _exploser(pos: Vector2, ctx: Dictionary) -> void:
	var gerbe = CPUParticles2D.new()
	gerbe.pause_mode = Node.PAUSE_MODE_PROCESS
	gerbe.z_index = z_index
	gerbe.position = pos
	gerbe.local_coords = false
	gerbe.texture = texture
	gerbe.amount = count_long if ctx.longue else count_short
	gerbe.lifetime = lifetime
	gerbe.one_shot = true
	gerbe.explosiveness = 1.0
	gerbe.direction = Vector2(0, -1)
	gerbe.spread = 180.0
	gerbe.gravity = Vector2.ZERO
	gerbe.initial_velocity = speed
	gerbe.initial_velocity_random = 0.6
	gerbe.damping = damping
	gerbe.angular_velocity = 90.0
	gerbe.angular_velocity_random = 1.0
	gerbe.scale_amount = size
	gerbe.scale_amount_random = 0.6
	var courbe = Curve.new()
	courbe.add_point(Vector2(0.0, 0.3))
	courbe.add_point(Vector2(0.12, 1.0))
	courbe.add_point(Vector2(1.0, 0.0))
	gerbe.scale_amount_curve = courbe
	var degrade = Gradient.new()
	degrade.set_color(0, color_start)
	degrade.set_color(1, color_end)
	degrade.add_point(0.5, color_middle)
	gerbe.color_ramp = degrade
	gerbe.hue_variation = hue_variation
	gerbe.hue_variation_random = 1.0
	if additive:
		var mat = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		gerbe.material = mat
	ctx.scene.add_child(gerbe)
	gerbe.emitting = true
	# Se supprime une fois toutes les particules éteintes.
	# create_timer(durée, true) : le « true » = le minuteur tourne même en pause.
	ctx.scene.get_tree().create_timer(gerbe.lifetime + 0.3, true).connect("timeout", gerbe, "queue_free")
