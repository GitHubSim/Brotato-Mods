extends Node

# =============================================================================
#  LA CAMÉRA pendant un interlude. Celle du jeu suit le joueur toute seule ;
#  ici on lui retire la main, on la fait glisser, puis on la lui rend.
# =============================================================================

var main = null

var _prise := false
var _bouge := false
var _relacher_apres := false
var _depart_position := Vector2.ZERO
var _depart_zoom := Vector2.ONE
var _tween: Tween
var _secousse := 0.0
var _suivi = null      # le nœud que la caméra suit (suivre())
var _secousse_duree := 0.0
var _secousse_temps := 0.0


func _ready() -> void:
	# Passe APRÈS le Screenshaker du jeu, qui remet le décalage à zéro à
	# chaque image (plus le nombre est grand, plus on passe tard)
	process_priority = 100
	_tween = Tween.new()
	add_child(_tween)
	_tween.connect("tween_all_completed", self, "_sur_arrivee")


# Un endroit de la carte : (0, 0) = coin haut gauche, (1, 1) = bas droite
func point_de_la_carte(part: Vector2) -> Vector2:
	var carte = ZoneService.get_current_zone_rect()
	return carte.position + carte.size * part


# « zoom » : 1 = normal, 2 = deux fois plus près. (Pour Camera2D, c'est
# l'inverse : plus le nombre est petit, plus on est près. D'où 1.0 / zoom.)
func aller(position: Vector2, zoom: float, duree: float, vitesse_constante := false) -> void:
	_prendre()
	_glisser(position, Vector2.ONE / max(0.1, zoom), duree, vitesse_constante)


# Suit un nœud (un personnage qui marche) : la caméra reste centrée sur lui,
# à chaque image, jusqu'au prochain aller(), rendre() ou relacher(). Seul le
# zoom glisse, en « duree » secondes (0 = d'un coup).
func suivre(noeud: Node2D, zoom: float, duree: float) -> void:
	_prendre()
	var cam = main._camera
	_bouge = true
	_relacher_apres = false
	_tween.remove_all()
	_tween.interpolate_property(cam, "zoom", cam.zoom, Vector2.ONE / max(0.1, zoom), max(duree, 0.01), Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	_tween.start()
	_suivi = noeud
	cam.global_position = noeud.global_position


# Où est la caméra, et son zoom (dans le sens de aller() : 2 = plus près)
func position_actuelle() -> Vector2:
	return main._camera.global_position


func zoom_actuel() -> float:
	return 1.0 / main._camera.zoom.x


# Ce que la caméra voit, en pixels de la carte
func taille_vue() -> Vector2:
	return main.get_viewport().get_visible_rect().size * main._camera.zoom.x


# Le zoom qui montre toute la carte
func zoom_carte_entiere() -> float:
	var ecran = main.get_viewport().get_visible_rect().size
	var carte = ZoneService.get_current_zone_rect().size
	return min(ecran.x / carte.x, ecran.y / carte.y)


# Revient sur les joueurs. Rend false s'il n'y a rien à faire.
# relacher_apres : une fois arrivée, le jeu reprend la caméra.
func rendre(duree: float, relacher_apres := false) -> bool:
	if not _prise:
		return false
	_glisser(_position_des_joueurs(), _depart_zoom, duree)
	_relacher_apres = relacher_apres
	return true


func occupee() -> bool:
	return _bouge


func _sur_arrivee() -> void:
	_bouge = false
	if _relacher_apres:
		_relacher_apres = false
		# Après l'image en cours : on n'efface pas un Tween pendant qu'il travaille
		call_deferred("relacher")


# La caméra du jeu reprend la main
func relacher() -> void:
	_secousse_temps = 0.0
	if not _prise:
		return
	_prise = false
	_bouge = false
	_suivi = null
	_tween.remove_all()
	main._camera.zoom = _depart_zoom
	main._camera.set_process(true)
	main._camera.set_physics_process(true)


func trembler(force: float, duree: float) -> void:
	# Le réglage « Tremblements d'écran » du joueur est respecté
	if not ProgressData.settings.screenshake:
		return
	_secousse = force
	_secousse_duree = duree
	_secousse_temps = duree


func _process(delta: float) -> void:
	if _suivi != null:
		if is_instance_valid(_suivi):
			main._camera.global_position = _suivi.global_position
		else:
			_suivi = null
	if _secousse_temps <= 0.0:
		return
	_secousse_temps = max(0.0, _secousse_temps - delta)
	# De plus en plus faible ; à la fin, force 0 : la caméra est bien remise
	var force = _secousse * _secousse_temps / _secousse_duree
	main._camera.offset = Vector2(rand_range(-1, 1), rand_range(-1, 1)) * force


func _prendre() -> void:
	if _prise:
		return
	_prise = true
	_depart_position = main._camera.global_position
	_depart_zoom = main._camera.zoom
	main._camera.set_process(false)
	main._camera.set_physics_process(false)


func _glisser(position: Vector2, zoom: Vector2, duree: float, vitesse_constante := false) -> void:
	var courbe = Tween.TRANS_LINEAR if vitesse_constante else Tween.TRANS_SINE
	duree = max(duree, 0.01)   # 0 = un plan coupé, sans glisser
	var cam = main._camera
	_suivi = null
	_bouge = true
	_relacher_apres = false
	_tween.remove_all()
	_tween.interpolate_property(cam, "global_position", cam.global_position, position, duree, courbe, Tween.EASE_IN_OUT)
	_tween.interpolate_property(cam, "zoom", cam.zoom, zoom, duree, courbe, Tween.EASE_IN_OUT)
	_tween.start()


# En solo, le joueur a pu bouger depuis : on demande au jeu où il mettrait sa
# caméra maintenant (il la place, on lit, on la remet). En coop, la caméra du
# jeu glisse toute seule : on revient au point de départ.
func _position_des_joueurs() -> Vector2:
	var cam = main._camera
	if RunData.is_coop_run or cam._get_alive_targets().empty():
		return _depart_position
	var position = cam.global_position
	var zoom = cam.zoom
	cam.zoom = _depart_zoom
	cam._update_position(cam._get_alive_targets(), 0.0)
	var resultat = cam.global_position
	cam.global_position = position
	cam.zoom = zoom
	return resultat


func _exit_tree() -> void:
	if main != null and is_instance_valid(main._camera):
		main._camera.offset = Vector2.ZERO
