extends Node2D

# =============================================================================
#  Traînée de sang du Soulreaver : rubans de sang laissés derrière les lames
#  pendant qu'elles frappent (validée le 25/11, aperçu « balayage v5 »).
#
#  Posée comme enfant de la RACINE de la scène de l'arme (le nœud Weapon).
#  À chaque image où la hache frappe (sa zone de coups est active), on note
#  où se trouvent les points du tranchant DANS LE MONDE. Les rubans relient
#  ces positions passées : la traînée reste derrière, la hache, elle, avance.
#  Ce qui a plus de « Lifetime » secondes disparaît.
#
#  set_as_toplevel(true) : le nœud ne suit plus son parent (la hache) ; on
#  dessine directement en coordonnées du monde.
#  Unity : l'équivalent d'un TrailRenderer, fait à la main (il n'existe pas
#  tout fait dans Godot 3).
#
#  RÉGLAGES (Inspecteur) :
#    Bands : les bandes (ethbk_bande_trainee.gd). T2 : 1 petite, T3 : 2
#      petites, T4 : 2 petites + la moyenne, T5 : les 4.
#    Blade Start / Blade End : les deux bouts du tranchant, en pixels, depuis
#      le CENTRE de l'image de la hache (la hache dessinée tête à droite).
#    Colors : couleur selon l'âge (0 = tout près de la hache).
#    Edge … : liseré clair le long du tranchant, au tout début.
#    Drop … : gouttes de sang qui se détachent pendant le coup.
# =============================================================================

export(Array, Resource) var bands = []
export(float) var lifetime = 0.32
export(Vector2) var blade_start = Vector2(36, -26)
export(Vector2) var blade_end = Vector2(46, 26)
# Nombre de points mesurés le long du tranchant (plus = bandes plus précises)
export(int, 2, 32) var blade_samples = 13
export(Gradient) var colors = null
export(float, 0.0, 1.0) var max_alpha = 0.96
export(Color) var edge_color = Color(1.0, 0.47, 0.43, 0.86)
# Part de « Lifetime » pendant laquelle le liseré se voit
export(float, 0.0, 1.0) var edge_life = 0.3
export(float) var edge_width = 2.0
# Chance qu'une goutte se détache à chaque image du coup
export(float, 0.0, 1.0) var drop_chance = 0.25
export(Color) var drop_color = Color(0.67, 0.0, 0.04, 1.0)

var _arme = null
var _echantillons = []   # du plus ancien au plus récent : {age, pts (points du tranchant)}
var _gouttes = []        # {pos, vit, age, vie, rayon}


func _ready() -> void:
	_arme = get_parent()
	set_as_toplevel(true)
	global_position = Vector2.ZERO
	global_rotation = 0.0
	global_scale = Vector2.ONE


func _process(delta: float) -> void:
	if not is_instance_valid(_arme):
		return
	for e in _echantillons:
		e.age += delta
	while not _echantillons.empty() and _echantillons[0].age >= lifetime:
		_echantillons.pop_front()

	if _frappe():
		var pts = _points_du_tranchant()
		_echantillons.append({"age": 0.0, "pts": pts})
		if randf() < drop_chance:
			var pos = pts[0].linear_interpolate(pts[pts.size() - 1], randf())
			_gouttes.append({"pos": pos, "vit": Vector2(rand_range(-20, 20), rand_range(-50, -15)),
				"age": 0.0, "vie": rand_range(0.4, 0.8), "rayon": rand_range(1.0, 2.0)})

	var restantes = []
	for g in _gouttes:
		g.age += delta
		g.pos += g.vit * delta
		if g.age < g.vie:
			restantes.append(g)
	_gouttes = restantes
	update()


# La hache frappe = elle est en train d'attaquer ET sa zone de coups est active
func _frappe() -> bool:
	if not _arme.get("_is_shooting"):
		return false
	var hitbox = _arme.get("_hitbox")
	return hitbox != null and not hitbox.is_disabled()


# Les points du tranchant, dans le monde. Quand l'arme vise vers la gauche,
# le jeu retourne l'image (flip_v) : on retourne aussi nos points.
func _points_du_tranchant() -> Array:
	var sprite = _arme.sprite
	var pts = []
	var n = max(blade_samples, 2)
	for k in n:
		var p = blade_start.linear_interpolate(blade_end, float(k) / (n - 1))
		if sprite.flip_v:
			p.y = -p.y
		pts.append(sprite.to_global(sprite.offset + p))
	return pts


func _sur_tranchant(pts: Array, f: float) -> Vector2:
	f = clamp(f, 0.0, 1.0)
	var n = pts.size() - 1
	var jf = f * n
	var j = int(min(floor(jf), n - 1))
	return pts[j].linear_interpolate(pts[j + 1], jf - j)


# Les deux bords d'une bande dans un échantillon, selon son âge
func _bords(bande, e: Dictionary, vie: float) -> Array:
	var u = min(1.0, e.age / vie)
	var vague = 1.0 + bande.wave_amplitude * sin(e.age / lifetime * bande.wave_frequency + bande.wave_phase)
	var demi = bande.half_width * vague * pow(1.0 - u, 0.9)
	return [_sur_tranchant(e.pts, bande.center - demi), _sur_tranchant(e.pts, bande.center + demi)]


func _draw() -> void:
	var nb = _echantillons.size()
	for bande in bands:
		if bande == null:
			continue
		var vie = lifetime * bande.life
		for i in range(nb - 1):
			var vieux = _echantillons[i]
			var jeune = _echantillons[i + 1]
			if jeune.age >= vie:
				continue
			var u = min(1.0, vieux.age / vie)
			var a = _bords(bande, vieux, vie)
			var b = _bords(bande, jeune, vie)
			var c = colors.interpolate(u) if colors != null else Color(0.8, 0.0, 0.06)
			c.a *= max_alpha * pow(1.0 - u, 1.1)
			_triangle(a[0], a[1], b[1], c)
			_triangle(a[0], b[1], b[0], c)

	# Liseré clair le long des deux bouts du tranchant, juste derrière la lame
	for i in range(nb - 1):
		var e = _echantillons[i]
		var u = e.age / max(lifetime * edge_life, 0.001)
		if u >= 1.0:
			continue
		var c = edge_color
		c.a *= 1.0 - u
		var s = _echantillons[i + 1]
		for k in [0, e.pts.size() - 1]:
			draw_line(e.pts[k], s.pts[k], c, edge_width)

	for g in _gouttes:
		var c = drop_color
		c.a *= 1.0 - g.age / g.vie
		draw_circle(g.pos, g.rayon, c)


# Un morceau de ruban. On dessine des TRIANGLES plutôt qu'un quadrilatère :
# quand la hache tourne vite, les 4 coins peuvent se croiser ou s'aligner,
# et Godot n'arrive plus à découper la forme (« Invalid polygon data,
# triangulation failed » des centaines de fois dans le journal). Un
# triangle trop plat (aire quasi nulle) est simplement sauté.
func _triangle(p1: Vector2, p2: Vector2, p3: Vector2, c: Color) -> void:
	var aire = abs((p2 - p1).cross(p3 - p1)) / 2.0
	if aire < 0.05:
		return
	draw_colored_polygon(PoolVector2Array([p1, p2, p3]), c)
