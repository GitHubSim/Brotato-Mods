extends "res://items/global/effect.gd"

# =============================================================================
#  Effet « Classe ajoutée » : toutes les armes du perso comptent aussi dans
#  la classe « Classe » (ex. Berserker : Lame, donc vol de vie de classe).
#
#  Key reste VIDE : le jeu n'applique rien lui-même. C'est l'extension
#  extensions/run_data.gd (update_sets) qui ajoute la classe aux armes le
#  temps du calcul des classes, puis la retire : les fiches des armes ne
#  sont jamais modifiées pour les autres persos.
#  Texte : Text Key, avec {0} = le nom de la classe.
# =============================================================================

export(Resource) var classe = null


func get_args(_player_index: int) -> Array:
	return [tr(classe.name) if classe != null else ""]
