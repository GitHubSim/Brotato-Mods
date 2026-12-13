extends "res://entities/units/player/player.gd"

# =============================================================================
#  Consommables refusés (bibliothèque Transformations) : la patate ne les
#  ATTIRE plus non plus.
#
#  Le jeu attire un consommable qui soigne (le fruit) dès qu'il entre dans
#  la zone d'attraction et que la patate n'a pas tous ses PV
#  (_on_ItemAttractArea_area_entered), SANS demander s'il peut être ramassé.
#  Pour un fruit refusé (ex. Carnivore du Loup-garou), le fruit venait donc
#  vers la patate puis restait collé à elle, jamais ramassé. On l'ignore :
#  il reste où il est. Les autres consommables (fruits de mutation,
#  caisses…) ne sont pas touchés, ni le reste de la fonction du jeu.
#
#  Fonction ORDINAIRE (branchée sur un signal) : on appelle la version du
#  jeu avec le point.
# =============================================================================


func _on_ItemAttractArea_area_entered(item: Item) -> void:
	if item is Consumable and RunData.has_method("ethtr_refuse") and RunData.ethtr_refuse(item.consumable_data, player_index):
		return
	._on_ItemAttractArea_area_entered(item)
