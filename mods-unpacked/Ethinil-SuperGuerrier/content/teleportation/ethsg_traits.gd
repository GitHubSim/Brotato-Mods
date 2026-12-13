extends Node2D

# =============================================================================
#  Les traits de lumière d'UNE téléportation, à UN endroit (départ ou
#  arrivée). Le nœud est posé dans la scène de combat à l'endroit voulu,
#  dessine ses traits avec _draw(), puis se détruit tout seul.
#
#  Pas de shader ni d'image : chaque trait est dessiné 3 fois avec
#  draw_line() :
#    - un trait large et très transparent (le halo) ;
#    - un trait moyen, à moitié transparent ;
#    - le trait fin au centre (le « cœur », blanc ou de la couleur).
#  Superposés, ils donnent l'impression que la ligne brille.
#
#  Départ  : chaque trait glisse vers le haut OU vers le bas en s'éteignant.
#  Arrivée : chaque trait part un peu plus loin, revient vers la patate en
#            raccourcissant, puis s'éteint.
# =============================================================================

var _r              # les réglages (ethsg_effet_teleportation.gd)
var _arrivee := false
var _couleur := Color(1, 1, 1, 1)
var _temps := 0.0
var _duree := 0.3
var _traits := []   # un dictionnaire par trait (voir init)


# reglages : l'effet ; arrivee : false = départ, true = arrivée ;
# couleur : celle des cheveux
func init(reglages, arrivee: bool, couleur: Color) -> void:
	_r = reglages
	_arrivee = arrivee
	_couleur = couleur
	_duree = _r.appear_time if arrivee else _r.vanish_time
	var hasard = RandomNumberGenerator.new()
	hasard.randomize()
	for _i in _r.streak_count:
		_traits.append({
			"x": hasard.randf_range(-_r.streak_spread.x, _r.streak_spread.x),
			"y": hasard.randf_range(-_r.streak_spread.y, _r.streak_spread.y),
			"longueur": hasard.randf_range(_r.streak_min_length, _r.streak_max_length),
			"epaisseur": hasard.randf_range(_r.streak_min_width, _r.streak_max_width),
			# -1 = vers le haut, 1 = vers le bas (en Godot, y descend)
			"sens": -1.0 if hasard.randf() < 0.5 else 1.0,
			# Chaque trait a sa vitesse et un petit retard : ils ne bougent
			# pas tous ensemble
			"vitesse": hasard.randf_range(0.8, 1.25),
			"retard": hasard.randf_range(0.0, 0.05),
		})


func _process(delta: float) -> void:
	_temps += delta
	# Le plus lent des traits : durée × 1,25 + retard maximum
	if _temps > _duree * 1.25 + 0.05:
		queue_free()
		return
	update()  # redemande un _draw() (Godot 3 ; en Godot 4 : queue_redraw())


func _draw() -> void:
	for t in _traits:
		# u : avancement de CE trait, de 0 à 1
		var u = (_temps - t.retard) / (_duree * t.vitesse)
		if u < 0.0 or u > 1.0:
			continue
		var decalage: float
		var longueur: float
		var x: float = t.x
		var y: float = t.y
		var alpha: float
		if _arrivee:
			# k : 0 -> 1 qui ralentit à la fin (on « atterrit »)
			var k = 1.0 - (1.0 - u) * (1.0 - u)
			decalage = -t.sens * _r.streak_move_distance * (1.0 - k)
			longueur = t.longueur * (1.0 - 0.5 * k)
			x *= 1.0 - 0.6 * k   # les traits se resserrent sur la patate
			y *= 1.0 - 0.6 * k
			alpha = 1.0 - max(0.0, (u - 0.7) / 0.3)
		else:
			decalage = t.sens * _r.streak_move_distance * pow(u, 1.6)
			longueur = t.longueur
			alpha = 1.0 - u * u
		_trait(Vector2(x, y + decalage), longueur, t.epaisseur, alpha)


func _trait(centre: Vector2, longueur: float, epaisseur: float, alpha: float) -> void:
	var haut = centre - Vector2(0, longueur / 2.0)
	var bas = centre + Vector2(0, longueur / 2.0)
	var c = _couleur
	draw_line(haut, bas, Color(c.r, c.g, c.b, 0.25 * alpha), epaisseur * 3.0, true)
	draw_line(haut, bas, Color(c.r, c.g, c.b, 0.6 * alpha), epaisseur * 1.8, true)
	var coeur = Color(1, 1, 1, alpha) if _r.white_core else Color(c.r, c.g, c.b, alpha)
	draw_line(haut, bas, coeur, max(1.0, epaisseur * 0.6), true)
