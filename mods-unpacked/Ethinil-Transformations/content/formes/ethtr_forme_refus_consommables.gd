extends "res://mods-unpacked/Ethinil-Transformations/content/formes/ethtr_forme.gd"

# =============================================================================
#  Effet de forme « Refus de consommables » : pendant la forme, le joueur ne
#  ramasse plus certains consommables (ex. Loup-garou carnivore : pas de
#  fruits). Ils restent au sol et ne sont plus attirés vers lui ; en coop,
#  les autres joueurs peuvent toujours les prendre.
#
#  Le jeu a déjà la bonne « porte » : RunData.can_pick_up_consumable(), que
#  le joueur appelle avant de ramasser ou d'attirer un consommable (c'est elle
#  qui fait refuser les fruits mutants au personnage méca). L'extension
#  extensions/run_data.gd y ajoute notre liste de refus.
#
#  Refused Consumables : les ids des consommables du jeu
#    consumable_fruit (le fruit qui soigne), consumable_poisoned_fruit,
#    consumable_item_box (caisse), consumable_legendary_item_box…
# =============================================================================

export(Array, String) var refused_consumables = ["consumable_fruit"]


func appliquer(player_index: int, _joueur) -> void:
	_compter(player_index, 1)


func retirer(player_index: int, _joueur) -> void:
	_compter(player_index, -1)


# On COMPTE les refus (au lieu d'un simple oui/non) : si deux formes refusent
# le même fruit, en retirer une ne doit pas annuler l'autre.
func _compter(player_index: int, sens: int) -> void:
	if not RunData.has_method("ethtr_refus_modifier"):
		return
	for id in refused_consumables:
		RunData.ethtr_refus_modifier(player_index, Keys.generate_hash(id), sens)
