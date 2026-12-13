extends "res://items/global/effect.gd"

# =============================================================================
#  Un effet du jeu tout à fait normal (il s'applique pareil), mais SANS
#  LIGNE dans la description : quand get_text renvoie un texte vide, le jeu
#  supprime la ligne.
#  Utilisé pour « pas d'armes de mêlée » : il ne sert qu'à exclure
#  8R0-DR1LL des quêtes qui demandent une arme de mêlée (mod Quests) ; le
#  joueur n'a pas besoin de le lire (il n'a de toute façon qu'une arme).
# =============================================================================


func get_text(_player_index: int, _colored: bool = true) -> String:
	return ""
