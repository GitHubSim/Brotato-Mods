extends "res://items/global/effect.gd"

# =============================================================================
#  Effet « Gain par vague » : les modifications d'une stat sont augmentées de
#  Value % par vague. Ex. Berserker : PV Max +3 % par vague (vague 10 : +30 %).
#
#  Même chose que l'effet du Golem (« Les modifications de PV Max sont
#  augmentées de 50 % »), mais qui grandit au fil de la partie.
#
#  Key reste VIDE : le jeu n'applique rien lui-même. C'est l'extension
#  extensions/run_data.gd (get_stat_gain) qui ajoute Value × vague au gain.
#  Texte : Text Key, avec {0} = Value, {1} = le bonus actuel, {2} = la stat.
# =============================================================================

export(String) var stat_gain = "stat_max_hp"


func get_args(_player_index: int) -> Array:
	return [str(int(value)), str(bonus_actuel()), tr(stat_gain.to_upper())]


# Le bonus de gain en % pour la vague en cours.
# int(...) : « value » est un nombre à virgule (float) dans effect.gd, et
# max() renvoie aussi un float en Godot 3 : on convertit en entier.
func bonus_actuel() -> int:
	return int(value) * int(max(1, RunData.current_wave))
