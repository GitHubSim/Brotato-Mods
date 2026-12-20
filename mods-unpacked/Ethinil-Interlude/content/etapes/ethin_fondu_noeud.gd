extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# ÉTAPE « FONDU » : le voile est dans content/ethin_ecran.gd

var _reste := 0.0


func _ready() -> void:
	_reste = recette.seconds
	var ecran = lecteur.ecran
	if recette.fade == recette.Fade.FADE_OUT:
		ecran.voiler(recette.color, 1.0, recette.seconds)
	else:
		# Fade In et Flash : couvert d'un coup, puis on découvre
		ecran.voiler(recette.color, 1.0, 0.0)
		ecran.voiler(recette.color, 0.0, recette.seconds)
	jouer_son(recette.sound)


func _process(delta: float) -> void:
	_reste -= delta
	if _reste <= 0.0:
		set_process(false)
		terminer()
