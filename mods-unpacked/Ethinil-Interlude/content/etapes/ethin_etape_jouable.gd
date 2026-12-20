extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE JOUABLE (modèle de base des puzzles) : un objectif affiché, un temps
#  limite et une récompense, tous facultatifs. Le jeu n'est jamais figé :
#  « Freeze Game » est ignoré.
# =============================================================================

# Ce qu'il faut faire : une clé de traduction (vide = rien d'affiché)
export(String) var objective = ""
# En secondes. 0 = pas de limite. Temps écoulé : pas de récompense, et
# l'interlude continue.
export(float, 0.0, 300.0) var time_limit = 0.0
# Matériaux donnés à chaque joueur en cas de réussite
export(int, 0, 1000) var reward_materials = 0
export(AudioStream) var success_sound = null


func veut_figer() -> bool:
	return false
