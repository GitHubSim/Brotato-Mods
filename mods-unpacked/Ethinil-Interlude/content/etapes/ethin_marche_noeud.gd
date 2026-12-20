extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# ÉTAPE « MARCHE » : on note la cible de chaque marcheur (lue par
# extensions/player.gd), on attend qu'ils soient arrivés, puis on l'efface.

const ETHIN_API = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")

var _point := Vector2.ZERO
var _marcheurs := []
var _temps := 0.0


func _ready() -> void:
	_point = lecteur.point_de_la_carte(recette.map_point)
	for joueur in main._players:
		if not is_instance_valid(joueur) or joueur.dead:
			continue
		if recette.only_speaker and joueur.player_index != ETHIN_API.joueur_qui_parle():
			continue
		_marcheurs.append(joueur)
		# On vise le point d'arrêt, sur la ligne joueur -> point
		var vers = _point - joueur.global_position
		var cible = _point - vers.normalized() * recette.stop_distance if vers.length() > recette.stop_distance else joueur.global_position
		ETHIN_API.marcher_vers(joueur.player_index, cible, recette.speed_factor)
	if recette.camera_zoom > 0.0 and not _marcheurs.empty():
		lecteur.camera.suivre(_marcheurs[0], recette.camera_zoom, recette.camera_seconds)


func _process(delta: float) -> void:
	_temps += delta
	var arrives = true
	for joueur in _marcheurs:
		if not is_instance_valid(joueur):
			continue
		var cible = ETHIN_API.cible_marche(joueur.player_index)
		if cible != null and joueur.global_position.distance_to(cible) > 10.0:
			arrives = false
	if arrives or _temps >= recette.max_seconds:
		set_process(false)
		terminer()


# L'étape finie, passée ou interrompue : plus personne ne marche tout seul
func _exit_tree() -> void:
	for joueur in _marcheurs:
		if is_instance_valid(joueur):
			ETHIN_API.arreter_marche(joueur.player_index)
