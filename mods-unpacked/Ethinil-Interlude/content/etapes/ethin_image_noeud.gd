extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# ÉTAPE « IMAGE » : à l'écran

var _temps := 0.0


func _ready() -> void:
	var taille = lecteur.ecran.taille
	# Devant le fondu (enfant 0), derrière les barres et les textes
	lecteur.ecran.move_child(cadre(), 1)
	cadre().modulate.a = 0.0
	if recette.image != null:
		var dessin = Sprite.new()
		dessin.texture = recette.image
		dessin.position = taille * recette.screen_position
		dessin.scale = Vector2.ONE * (taille.y * recette.screen_height / recette.image.get_height())
		cadre().add_child(dessin)
	if recette.scene != null:
		# Un point d'accroche : marche avec une scène Node2D comme Control
		var support = Node2D.new()
		support.position = taille * recette.screen_position
		support.add_child(recette.scene.instance())
		cadre().add_child(support)
	jouer_son(recette.sound)


func _process(delta: float) -> void:
	_temps += delta
	var alpha = 1.0
	if recette.fade_seconds > 0.0:
		alpha = _temps / recette.fade_seconds
		if recette.seconds > 0.0:
			alpha = min(alpha, (recette.seconds - _temps) / recette.fade_seconds)
	cadre().modulate.a = clamp(alpha, 0.0, 1.0)
	if recette.seconds > 0.0 and _temps >= recette.seconds:
		set_process(false)
		terminer()


func accompagne() -> bool:
	return recette.seconds <= 0.0
