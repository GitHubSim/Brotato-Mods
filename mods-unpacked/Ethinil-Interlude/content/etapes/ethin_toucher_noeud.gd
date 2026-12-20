extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_jouable_noeud.gd"

# ÉTAPE « TOUCHER » : ce qui se passe

var _a_toucher: Array = []


func preparer_jeu() -> void:
	_a_toucher = lecteur.objets_de(recette).duplicate()
	if recette.include_dropped:
		_a_toucher += lecteur.objets_laches()
	if _a_toucher.empty():
		# Rien à ramasser (boss disparu au temps limite) : on passe
		set_process(false)
		terminer()


func jouer(_delta: float) -> void:
	var presents = joueurs()
	for objet in _a_toucher.duplicate():
		if not objet.on_arrive(presents):
			continue
		_a_toucher.erase(objet)
		jouer_son(recette.touch_sound)
		if recette.pick_up and objet.arme != "" and lecteur.montrer_arme(objet.dernier_arrive, objet.arme):
			objet.partir(0.01)
		elif recette.pick_up and recette.hold_up:
			objet.brandir(objet.dernier_arrive)
		elif recette.pick_up:
			objet.partir(0.2)
		else:
			objet.rebondir()
			objet.eclairer(true)
	if _a_toucher.empty():
		reussir()
