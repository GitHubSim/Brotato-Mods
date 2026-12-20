extends "res://items/global/effect.gd"

# =============================================================================
#  Effet « Stat par vague » : +Value à une stat à chaque vague.
#  Ex. Berserker : +1 Régénération de PV par vague (vague 10 : +10).
#
#  Key reste VIDE : c'est l'extension extensions/run_data.gd (get_stat) qui
#  ajoute Value × vague. Ce bonus passe par le gain de la stat, comme un
#  bonus normal : pendant la quête de la hache (Régénération -100 %), il
#  tombe donc à 0 tout seul.
#  Texte : Text Key, avec {0} = Value, {1} = le bonus actuel, {2} = la stat.
# =============================================================================

export(String) var stat_vague = "stat_hp_regeneration"


func get_args(_player_index: int) -> Array:
	return [str(int(value)), str(bonus_actuel()), tr(stat_vague.to_upper())]


# Le bonus pour la vague en cours (int() : value et max() sont des float)
func bonus_actuel() -> int:
	return int(value) * int(max(1, RunData.current_wave))
