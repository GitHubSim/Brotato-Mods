extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# =============================================================================
#  Couche « Slide » (glissement) : une image qui ARRIVE puis s'arrête.
#
#  Deux façons d'arriver (« Motion ») :
#    Slide : l'image entière glisse depuis un bord de l'écran jusqu'à la
#            cible (un katana qui traverse, un logo qui tombe…) ;
#    Wipe  : l'image est déjà à sa place mais se DÉVOILE depuis un côté,
#            comme une lame qui sort du fourreau ou un éclair qui tombe du
#            ciel (« Enter From » = Top : elle se dessine de haut en bas).
#            Le côté est celui de l'image AVANT sa rotation.
#
#  Cible : le centre de l'écran ou la patate, plus un décalage en part de la
#  hauteur de l'écran (0, -0.3 = 30 % d'écran plus haut).
#
#  Le temps est en PART de la cinématique (0,3 = à 30 %) : la même recette
#  marche en version longue et en version courte.
#  La courbe (« Transition » + « Easing ») : les mêmes que les Tweens de
#  Godot. Expo Out = arrive très vite et freine sec ; Back Out = dépasse un
#  peu puis revient ; Bounce Out = rebondit en arrivant.
#
#  Sortie (« Exit Mode ») :
#    Stay : reste jusqu'à la fin ;  Fade Out : s'efface sur place ;
#    Exit Opposite Side : continue son chemin (Slide) ou s'efface depuis le
#      même côté (Wipe : la queue de l'éclair disparaît en dernier) ;
#    Go Back : repart d'où elle vient.
# =============================================================================

export(Texture) var image = null
export(float, 0.0, 1.0) var opacity = 1.0
# Hauteur de l'image, en part de la hauteur de l'écran (0 = taille réelle)
export(float, 0.0, 3.0) var size = 0.5
export(float, -360.0, 360.0) var rotation_degrees = 0.0
export(bool) var flip_h = false
export(int, "Left", "Right", "Top", "Bottom") var enter_from = 0
export(int, "Slide", "Wipe") var motion = 0
export(int, "Screen center", "Potato") var target = 0
export(Vector2) var target_offset = Vector2.ZERO
# Arrivée : commence à « Start At », est en place à « Arrive At »
export(float, 0.0, 1.0) var start_at = 0.0
export(float, 0.0, 1.0) var arrive_at = 0.3
export(int, "Linear", "Sine", "Quad", "Cubic", "Expo", "Back", "Bounce", "Elastic") var transition = 4
export(int, "In", "Out", "In Out") var easing = 1
# Sortie : commence à « Exit At », dure « Exit Duration »
export(int, "Stay", "Fade Out", "Exit Opposite Side", "Go Back") var exit_mode = 1
export(float, 0.0, 1.0) var exit_at = 0.85
export(float, 0.0, 1.0) var exit_duration = 0.15
# Surexposition au moment fort (0 = aucune ; 1 = deux fois plus lumineux)
export(float) var glow = 0.0

const SORTIE_RESTE = 0
const SORTIE_FONDU = 1
const SORTIE_TRAVERSE = 2
const SORTIE_RETOUR = 3


func creer(ctx: Dictionary):
	var s = Sprite.new()
	s.texture = image
	s.z_index = z_index
	s.flip_h = flip_h
	s.rotation_degrees = rotation_degrees
	s.region_enabled = motion == 1
	s.visible = false
	if image != null:
		var h = image.get_size().y
		var e = 1.0 if size <= 0.0 else size * ecran_monde(ctx).size.y / h
		s.scale = Vector2(e, e)
	return s


# Le moment fort : on le note sur le nœud (la lueur part de là)
func switch_point(noeud, _ctx: Dictionary) -> void:
	noeud.set_meta("ethtr_bascule", true)


func mettre_a_jour(noeud, u: float, temps: float, ctx: Dictionary) -> void:
	if image == null:
		return
	if u < start_at:
		noeud.visible = false
		return
	noeud.visible = true
	# Arrivée : a de 0 à 1 ; sortie : d de 0 à 1
	var a = courbe_tween((u - start_at) / max(arrive_at - start_at, 0.0001), transition, easing)
	var d = 0.0
	if exit_mode != SORTIE_RESTE and u >= exit_at:
		d = clamp((u - exit_at) / max(exit_duration, 0.0001), 0.0, 1.0)
	var arrivee = point_cible(ctx, target, target_offset)
	var alpha = opacity
	if motion == 0:
		_glisser(noeud, a, d, arrivee, ctx)
	else:
		noeud.position = arrivee
		_devoiler(noeud, a, d)
	if exit_mode == SORTIE_FONDU:
		alpha *= 1.0 - d
	# Lueur au moment fort, qui retombe
	var lum = 1.0
	if glow > 0.0 and noeud.has_meta("ethtr_bascule"):
		if not noeud.has_meta("ethtr_bascule_temps"):
			noeud.set_meta("ethtr_bascule_temps", temps)
		var depuis = temps - noeud.get_meta("ethtr_bascule_temps")
		lum = 1.0 + glow * max(0.0, 1.0 - depuis / 0.4)
	noeud.modulate = Color(lum, lum, lum, alpha)


# Slide : la position va du hors-champ à la cible, puis éventuellement
# continue (de l'autre côté) ou revient.
func _glisser(noeud, a: float, d: float, arrivee: Vector2, ctx: Dictionary) -> void:
	var depart = _hors_champ(arrivee, enter_from, noeud, ctx)
	var pos = depart.linear_interpolate(arrivee, a)
	if d > 0.0:
		var k = courbe_tween(d, transition, 0)
		if exit_mode == SORTIE_TRAVERSE:
			pos = arrivee.linear_interpolate(_hors_champ(arrivee, _oppose(enter_from), noeud, ctx), k)
		elif exit_mode == SORTIE_RETOUR:
			pos = arrivee.linear_interpolate(depart, k)
	noeud.position = pos


# Wipe : on montre seulement une partie de l'image (region_rect), qui
# grandit depuis le côté « Enter From ». Sprite.offset recale la partie
# visible pour que l'image reste à sa place.
func _devoiler(noeud, a: float, d: float) -> void:
	var t = image.get_size()
	var debut = 0.0      # part masquée côté entrée (pour la sortie)
	var fin = clamp(a, 0.0, 1.0)  # part visible jusqu'où
	if d > 0.0:
		var k = courbe_tween(d, transition, 0)
		if exit_mode == SORTIE_TRAVERSE:
			debut = k
		elif exit_mode == SORTIE_RETOUR:
			fin = fin * (1.0 - k)
	var horizontal = enter_from == 0 or enter_from == 1
	# Image retournée (Flip H) : le côté gauche de l'image s'affiche à droite
	var cote = enter_from
	if flip_h and horizontal:
		cote = _oppose(cote)
	var longueur = t.x if horizontal else t.y
	var p0 = debut * longueur
	var p1 = max(fin * longueur, p0)
	# Côté droit / bas : on compte depuis l'autre bord
	if cote == 1 or cote == 3:
		var q0 = longueur - p1
		var q1 = longueur - p0
		p0 = q0
		p1 = q1
	if horizontal:
		noeud.region_rect = Rect2(p0, 0, p1 - p0, t.y)
		noeud.offset = Vector2((p0 + p1) / 2.0 - t.x / 2.0, 0)
	else:
		noeud.region_rect = Rect2(0, p0, t.x, p1 - p0)
		noeud.offset = Vector2(0, (p0 + p1) / 2.0 - t.y / 2.0)
	noeud.visible = p1 - p0 > 0.5


# Le point juste hors de l'écran, du côté « cote », sur la même ligne (ou
# colonne) que la cible
func _hors_champ(arrivee: Vector2, cote: int, noeud, ctx: Dictionary) -> Vector2:
	var r = ecran_monde(ctx)
	var demi = (image.get_size() * noeud.scale).length() / 2.0
	if cote == 0:
		return Vector2(r.position.x - demi, arrivee.y)
	if cote == 1:
		return Vector2(r.end.x + demi, arrivee.y)
	if cote == 2:
		return Vector2(arrivee.x, r.position.y - demi)
	return Vector2(arrivee.x, r.end.y + demi)


static func _oppose(cote: int) -> int:
	return [1, 0, 3, 2][cote]
