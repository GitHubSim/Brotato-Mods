extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « CINÉMATIQUE » : des phrases qui s'enchaînent toutes seules, sans
#  personnage qui parle (une intro, une ambiance).
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_cinematique_noeud.gd")

# Les phrases : des clés de traduction (ou du texte direct, pour un essai)
export(Array, String) var texts = []
# Durée de chaque phrase, en secondes (apparition et disparition comprises)
export(float, 1.0, 20.0) var seconds_per_text = 3.5
# Son joué au début (vide = aucun)
export(AudioStream) var sound = null


func creer_noeud() -> Node:
	return NOEUD.new()
