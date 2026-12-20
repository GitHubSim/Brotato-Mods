extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# Les yeux passent de « Dark Eyes » à leur couleur (blanc = l'image telle quelle)

var _temps := 0.0
var _yeux := []


func _ready() -> void:
	_yeux = recette.yeux(main)


func _process(delta: float) -> void:
	_temps += delta
	var part = 1.0 if recette.seconds <= 0.0 else clamp(_temps / recette.seconds, 0.0, 1.0)
	for image in _yeux:
		if is_instance_valid(image):
			image.modulate = recette.dark_eyes.linear_interpolate(Color.white, part)
	if part >= 1.0:
		set_process(false)
		terminer()
