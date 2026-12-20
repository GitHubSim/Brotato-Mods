extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_jouable_noeud.gd"

# =============================================================================
#  ÉTAPE « PUZZLE DE LUMIÈRE » : ce qui se passe.
#
#  Le trajet du rayon (_tracer) : on part de la source et on avance tout
#  droit. On cherche la statue la plus proche sur le chemin. Si on en trouve
#  une, on repart d'elle, dans la direction où elle regarde. Et ainsi de
#  suite, jusqu'à la gemme, un mur, une statue mal tournée, ou une déjà vue
#  (sinon, 4 statues en carré se renverraient la lumière sans fin).
# =============================================================================

# Même ordre que Facing : haut, droite, bas, gauche
const DIRECTIONS = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
# De combien une statue peut être décalée du rayon, en pixels
const TOLERANCE = 40.0
# La gemme doit rester éclairée ce temps-là
const MAINTIEN = 0.4
# Temps passé sur l'image en diagonale quand une statue pivote
const PIVOT = 0.1
# Vitesse d'une statue qu'on pousse, en pixels par seconde (un joueur : 450)
const VITESSE_POUSSEE = 160.0
# Temps à rester sur la dalle pour recommencer, et sa taille
const TEMPS_DALLE = 1.0
const RAYON_DALLE = 60.0

var _gemme = null
var _statues: Array = []      # les objets posés sur la carte
var _sens: Array = []         # où chacune regarde (0 à 3)
var _pivots: Dictionary = {}  # statue en train de pivoter -> temps restant
var _touchees: Array = []     # les statues sur le trajet
var _gagne := false
var _temps_eclairee := 0.0
var _lignes: Array = []
var _depart: Array = []       # où elles regardaient au début (pour recommencer)
var _dalle: Sprite = null
var _temps_dalle := 0.0


func preparer_jeu() -> void:
	var objets = lecteur.objets_de(recette)
	_gemme = objets[0]
	_statues = objets.slice(1, objets.size() - 1) if objets.size() > 1 else []
	for statue in recette.statues:
		_sens.append(statue.facing)
	if recette.random_start:
		_melanger()
	for i in _statues.size():
		recette.orienter(_statues[i], _sens[i])
		_statues[i].oublier(joueurs())

	_depart = _sens.duplicate()
	for statue in recette.statues:
		if statue.can_push:
			_creer_rail(statue)
	if recette.reset_plate:
		_dalle = Sprite.new()
		_dalle.texture = recette.dessin("reset")
		_dalle.scale = Vector2.ONE * RAYON_DALLE * 2.0 / _dalle.texture.get_width()
		_dalle.position = lecteur.point_de_la_carte(recette.reset_point)
		lecteur.poser_au_sol(_dalle)

	# Deux traits l'un sur l'autre : une lueur large, un cœur clair
	var lueur = recette.light_color
	lueur.a = 0.35
	_lignes = [_creer_ligne(46.0, lueur), _creer_ligne(14.0, recette.light_color.lightened(0.5))]
	var source = Sprite.new()
	source.texture = recette.dessin("light")
	source.position = _a_hauteur(lecteur.point_de_la_carte(recette.light_point))
	lecteur.poser_au_sol(source)
	_redessiner()


func _melanger() -> void:
	# On garde le premier tirage ni résolu, ni trop facile. 50 essais au plus :
	# avec une seule statue, il n'existe pas de tirage « pas trop facile »
	for _essai in 50:
		for i in _sens.size():
			if recette.statues[i].can_turn:
				_sens[i] = randi() % 4
		if not _trop_facile():
			return


# true si c'est déjà résolu, ou s'il suffit de tourner UNE statue
func _trop_facile() -> bool:
	_tracer()
	if _gagne:
		return true
	for i in _sens.size():
		if not recette.statues[i].can_turn:
			continue
		var avant = _sens[i]
		for k in [1, 2, 3]:
			_sens[i] = (avant + k) % 4
			_tracer()
			if _gagne:
				_sens[i] = avant
				return true
		_sens[i] = avant
	return false


func jouer(delta: float) -> void:
	var presents = joueurs()
	for i in _statues.size():
		# On l'appelle même si elle ne tourne pas : elle suit qui est à côté
		if _statues[i].on_arrive(presents) and recette.statues[i].can_turn:
			_sens[i] = (_sens[i] + 1) % 4   # % 4 : après la gauche, le haut
			recette.orienter(_statues[i], _sens[i], true)
			_pivots[i] = PIVOT
			_statues[i].rebondir()
			jouer_son(recette.turn_sound)
	_pousser(presents, delta)
	_recommencer_si_dalle(presents, delta)
	# Fin du pivot : l'image finale, et la lumière suit
	for i in _pivots.keys():
		_pivots[i] -= delta
		if _pivots[i] <= 0.0:
			_pivots.erase(i)
			recette.orienter(_statues[i], _sens[i])
			_redessiner()
	_temps_eclairee = _temps_eclairee + delta if _gagne else 0.0
	if _temps_eclairee >= MAINTIEN:
		_gemme.rebondir()
		reussir()


# Un joueur pousse une statue s'il est contre elle ET s'il marche vers elle,
# dans l'axe du rail. Comparer deux directions, c'est le rôle de dot :
# 1 = même sens, 0 = à angle droit, -1 = sens opposé.
func _pousser(presents: Array, delta: float) -> void:
	for i in _statues.size():
		var statue = recette.statues[i]
		if not statue.can_push:
			continue
		var a = lecteur.point_de_la_carte(statue.map_point)
		var b = lecteur.point_de_la_carte(statue.push_to)
		var rail = (b - a).normalized()
		for joueur in presents:
			# Le joueur a un rayon de 24 : à 40 du bord, il est contre elle
			var vers = _statues[i].ecart(joueur.global_position)
			if vers.length() > 40.0:
				continue
			# +1 : vers Push To ; -1 : vers le départ ; 0 : pas dans l'axe
			var sens = 0
			for s in [1, -1]:
				if joueur._current_movement.normalized().dot(rail * s) > 0.6 and vers.normalized().dot(rail * s) > 0.6:
					sens = s
			if sens == 0:
				continue
			# Où elle est sur le rail, entre 0 et sa longueur
			var place = (_statues[i].global_position - a).dot(rail)
			place = clamp(place + sens * VITESSE_POUSSEE * delta, 0.0, a.distance_to(b))
			_statues[i].global_position = a + rail * place
			_redessiner()
			break


func _recommencer_si_dalle(presents: Array, delta: float) -> void:
	if _dalle == null:
		return
	var dessus = false
	for joueur in presents:
		dessus = dessus or joueur.global_position.distance_to(_dalle.global_position) < RAYON_DALLE
	if not dessus:
		_temps_dalle = 0.0
	elif _temps_dalle < TEMPS_DALLE:
		_temps_dalle += delta
		if _temps_dalle >= TEMPS_DALLE:
			_recommencer()
	# Elle s'éclaire peu à peu
	_dalle.modulate = Color.white.linear_interpolate(Color(1.6, 1.5, 1.0), min(1.0, _temps_dalle / TEMPS_DALLE))


func _recommencer() -> void:
	_pivots.clear()
	for i in _statues.size():
		_sens[i] = _depart[i]
		_statues[i].global_position = lecteur.point_de_la_carte(recette.statues[i].map_point)
		recette.orienter(_statues[i], _sens[i])
		_statues[i].oublier(joueurs())
	jouer_son(recette.turn_sound)
	_redessiner()


# La rainure au sol, pour montrer qu'elle se pousse, et jusqu'où
func _creer_rail(statue) -> void:
	for trait in [[26.0, Color(0, 0, 0, 0.55)], [14.0, Color(0.25, 0.22, 0.2, 1)]]:
		var ligne = _creer_ligne(trait[0], trait[1])
		ligne.points = PoolVector2Array([lecteur.point_de_la_carte(statue.map_point), lecteur.point_de_la_carte(statue.push_to)])


# Rend les points du trajet ; remplit _touchees et _gagne
func _tracer() -> PoolVector2Array:
	_touchees = []
	_gagne = false
	var position = lecteur.point_de_la_carte(recette.light_point)
	var direction = DIRECTIONS[recette.light_direction]
	var points = PoolVector2Array([position])
	while true:
		var trouve = _premier_sur(position, direction)
		if trouve == null:
			points.append(_jusqu_au_mur(position, direction))
			return points
		points.append(trouve.global_position)
		if trouve == _gemme:
			_gagne = true
			return points
		var i = _statues.find(trouve)
		if _touchees.has(i):
			return points
		# Elle ne dévie la lumière que si son bouclier est de côté. De dos, son
		# corps l'arrête ; de face, elle la renvoie d'où elle vient. Dans ces
		# deux cas, dot n'est pas 0 (0 = à angle droit).
		var sortie = DIRECTIONS[_sens[i]]
		if sortie.dot(direction) != 0.0:
			return points
		_touchees.append(i)
		position = trouve.global_position
		direction = sortie
	return points


func _premier_sur(depart: Vector2, direction: Vector2):
	var meilleur = null
	var distance = INF
	for objet in _statues + [_gemme]:
		var ecart = objet.global_position - depart
		# dot = la distance LE LONG du rayon (négative : derrière nous)
		var avance = ecart.dot(direction)
		var de_cote = (ecart - direction * avance).length()
		if avance > 10.0 and de_cote <= TOLERANCE and avance < distance:
			meilleur = objet
			distance = avance
	return meilleur


func _jusqu_au_mur(depart: Vector2, direction: Vector2) -> Vector2:
	var carte = ZoneService.get_current_zone_rect()
	match direction:
		Vector2.UP: return Vector2(depart.x, carte.position.y)
		Vector2.DOWN: return Vector2(depart.x, carte.end.y)
		Vector2.LEFT: return Vector2(carte.position.x, depart.y)
	return Vector2(carte.end.x, depart.y)


func _redessiner() -> void:
	var points = _tracer()
	for k in points.size():
		points[k] = _a_hauteur(points[k])
	for ligne in _lignes:
		ligne.points = points
	for i in _statues.size():
		_statues[i].eclairer(_touchees.has(i))
	_gemme.montrer(recette.dessin("on" if _gagne else "off"))


# Les positions sont celles des pieds ; le rayon passe à hauteur de bouclier
func _a_hauteur(point: Vector2) -> Vector2:
	return point + Vector2(0, -recette.statue_height * 0.45)


func _creer_ligne(largeur: float, couleur: Color) -> Line2D:
	var ligne = Line2D.new()
	ligne.width = largeur
	ligne.default_color = couleur
	ligne.joint_mode = Line2D.LINE_JOINT_ROUND
	ligne.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ligne.end_cap_mode = Line2D.LINE_CAP_ROUND
	lecteur.poser_au_sol(ligne)
	return ligne
