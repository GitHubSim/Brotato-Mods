extends "res://ui/menus/shop/synergy_container.gd"

# =============================================================================
#  Les panneaux de classes à côté de la fiche d'une arme (« Précis (2) +3 %
#  Chance critique… »). Le jeu en crée un par classe de l'arme, en lisant
#  item_data.sets.
#
#  Effet « Classe ajoutée » (ex. Berserker : Lame) : on ajoute la classe à
#  l'arme le temps de l'affichage (RunData.ethbk_ajouter_classes), puis on
#  la retire. La scène ne prévoit que 3 panneaux : s'il en faut plus, on
#  copie le premier.
# =============================================================================


func set_synergies_text(item_data: ItemParentData, player_index: int) -> void:
	var ajouts = []
	if item_data is WeaponData:
		ajouts = RunData.ethbk_ajouter_classes(item_data, player_index)
		if not ajouts.empty():
			while synergy_panels.size() < item_data.sets.size() and not synergy_panels.empty():
				var panneau = synergy_panels[0].duplicate()
				add_child(panneau)
				synergy_panels.append(panneau)
	.set_synergies_text(item_data, player_index)
	RunData.ethbk_retirer_classes(ajouts)
