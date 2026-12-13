extends "res://mods-unpacked/Ethinil-Transformations/content/formes/ethtr_forme.gd"

# =============================================================================
#  Effet de forme « Classes partagées » : pendant la forme, chaque arme
#  équipée compte pour les classes de toutes les autres, comme le Vagabond du
#  jeu (effet « all_weapons_count_for_sets », RunData.update_sets). Avec 6
#  armes différentes, toutes leurs classes sont au niveau 6.
#
#  À METTRE AVANT la Fusion dans « Form Effects » : le niveau des classes se
#  calcule sur la liste d'armes du jeu, et la Fusion la remplace ensuite par
#  les armes fusionnées (ex. 2 Griffes = niveau 2 seulement). Au retour, les
#  effets sont retirés dans l'ordre inverse : la Fusion a déjà remis les
#  vraies armes quand on recalcule.
# =============================================================================


func appliquer(player_index: int, _joueur) -> void:
	modifier_stats(player_index, ["all_weapons_count_for_sets"], [1], 1)
	_recalculer_classes(player_index)


func retirer(player_index: int, _joueur) -> void:
	modifier_stats(player_index, ["all_weapons_count_for_sets"], [1], -1)
	_recalculer_classes(player_index)


# La fonction du jeu : retire les bonus de classe actuels, recompte les
# classes, applique les nouveaux bonus
static func _recalculer_classes(player_index: int) -> void:
	RunData.update_sets(player_index)
	Utils.reset_stat_cache(player_index)
	RunData._are_player_stats_dirty[player_index] = true
