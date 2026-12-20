extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# ÉTAPE « ANIMATION » : ce qui se passe. Comme un flip-book : on montre une
# image, on attend, on passe à la suivante.

var _objet = null
var _numero := -1
var _reste := 0.0


func _ready() -> void:
	_objet = lecteur.objet_au_point(recette.map_point)
	if _objet == null:
		_objet = recette.OBJET.new()
		_objet.hauteur = recette.height
		lecteur.poser(recette, _objet, recette.map_point)
	jouer_son(recette.sound)


func _process(delta: float) -> void:
	_reste -= delta
	if _reste > 0.0:
		return
	_numero += 1
	if _numero >= recette.images.size():
		set_process(false)
		terminer()
		return
	_objet.montrer(recette.images[_numero])
	_reste = recette.seconds_per_image
	if _numero < recette.custom_seconds.size() and recette.custom_seconds[_numero] > 0.0:
		_reste = recette.custom_seconds[_numero]
