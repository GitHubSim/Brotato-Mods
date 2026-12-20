extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# ÉTAPE « TREMBLEMENT » : le travail est dans content/ethin_camera.gd

var _reste := 0.0


func _ready() -> void:
	_reste = recette.seconds
	lecteur.camera.trembler(recette.strength, recette.seconds)
	jouer_son(recette.sound)


func _process(delta: float) -> void:
	_reste -= delta
	if _reste <= 0.0:
		set_process(false)
		terminer()
