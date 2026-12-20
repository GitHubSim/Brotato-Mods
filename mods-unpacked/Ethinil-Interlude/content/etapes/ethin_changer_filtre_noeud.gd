extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# ÉTAPE « CHANGER DE FILTRE » : le passage se fait dans content/ethin_filtre_noeud.gd ;
# ici, on attend juste qu'il soit fini.

var _reste := 0.0


func _ready() -> void:
	_reste = recette.seconds
	lecteur.changer_filtre(recette.filter, recette.seconds, recette.keep_after_interlude)


func _process(delta: float) -> void:
	_reste -= delta
	if _reste <= 0.0:
		set_process(false)
		terminer()
