extends "res://items/global/effect.gd"

# =============================================================================
#  Effet « Stat figée » : une stat du personnage garde TOUJOURS la même
#  valeur, quels que soient ses objets. Ex. Berserker : Armure figée à -5.
#
#  Comment ça marche :
#  - Le calcul final d'une stat (RunData.get_stat) est intercepté par
#    l'extension extensions/run_data.gd : pour la stat figée, elle renvoie
#    « Valeur Figee » + l'ajustement (voir plus bas), sans regarder les objets.
#  - L'effet garde aussi sa partie normale du jeu : Key = « gain_stat_armor »
#    et Value = -100, soit -100 % de gain d'Armure. Ça met à 0 les bonus
#    temporaires (TempStats) et liés (LinkedStats), que le jeu ajoute APRÈS
#    RunData.get_stat mais en les multipliant par ce gain.
#  - Ajustement : une clé libre que d'autres effets peuvent modifier pour
#    décaler la valeur figée un moment. Ex. la Fatigue du Berserker ajoute -5
#    à « ethbk_stat_figee_ajustement » : l'Armure passe de -5 à -10.
#
#  Par Vague : ajouté à la valeur figée à chaque vague. Ex. Berserker :
#    Valeur Figee 0, Par Vague -1 -> vague 1 : -1, vague 20 : -20.
#
#  Texte : Text Key, avec {0} = la valeur actuelle, {1} = le nom de la stat,
#  {2} = Par Vague.
# =============================================================================

export(String) var stat_figee = "stat_armor"
export(int) var valeur_figee = -5
export(int) var par_vague = 0
export(String) var ajustement = "ethbk_stat_figee_ajustement"


# Ce que le texte affiche : {0} = valeur actuelle, {1} = stat, {2} = par vague
func get_args(_player_index: int) -> Array:
	return [str(valeur_de_base()), tr(stat_figee.to_upper()), str(par_vague)]


# Valeur figée pour la vague en cours (sans l'ajustement)
func valeur_de_base() -> int:
	return valeur_figee + par_vague * int(max(1, RunData.current_wave))


# Valeur finale de la stat pour ce joueur
func valeur(player_index: int) -> float:
	var effects = RunData.get_player_effects(player_index)
	return float(valeur_de_base() + effects.get(Keys.generate_hash(ajustement), 0))
