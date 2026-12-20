extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# =============================================================================
#  ÉTAPE « MOUVEMENT DE CAMÉRA » : on calcule où arriver et avec quel zoom ;
#  c'est content/ethin_camera.gd qui fait glisser.
# =============================================================================

var _reste := 0.0


func _ready() -> void:
	_reste = recette.seconds
	var cam = lecteur.camera
	var position = cam.position_actuelle()
	var zoom = cam.zoom_actuel()
	var pas = cam.taille_vue() * recette.distance
	# match = le switch de GDScript
	match recette.movement:
		recette.Movement.BACK_TO_PLAYERS:
			cam.rendre(recette.seconds)
			return
		recette.Movement.TO_MAP_POINT:
			position = cam.point_de_la_carte(recette.map_point)
			zoom = recette.zoom
		recette.Movement.ZOOM_IN:
			zoom *= recette.zoom
		recette.Movement.ZOOM_OUT:
			zoom /= recette.zoom
		recette.Movement.TRAVEL_LEFT:
			position.x -= pas.x
		recette.Movement.TRAVEL_RIGHT:
			position.x += pas.x
		recette.Movement.TRAVEL_UP:
			position.y -= pas.y   # y va vers le BAS dans Godot (Unity : le haut)
		recette.Movement.TRAVEL_DOWN:
			position.y += pas.y
		recette.Movement.SHOW_WHOLE_MAP:
			position = cam.point_de_la_carte(Vector2(0.5, 0.5))
			zoom = cam.zoom_carte_entiere()
	cam.aller(position, zoom, recette.seconds, recette.constant_speed)


func _process(delta: float) -> void:
	_reste -= delta
	if _reste <= 0.0 and not lecteur.camera.occupee():
		set_process(false)
		if recette.movement == recette.Movement.BACK_TO_PLAYERS:
			# Le jeu reprend la caméra : elle suit de nouveau les joueurs
			lecteur.camera.relacher()
		terminer()
