extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « TREMBLEMENT » : l'écran tremble, de moins en moins fort. Rien ne
#  bouge si le joueur a coupé les tremblements dans ses options.
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_tremblement_noeud.gd")

# Décalage maximum, en pixels (repère : un coup reçu = 5)
export(float, 1.0, 100.0) var strength = 15.0
export(float, 0.1, 20.0) var seconds = 1.5
export(AudioStream) var sound = null


func creer_noeud() -> Node:
	return NOEUD.new()
