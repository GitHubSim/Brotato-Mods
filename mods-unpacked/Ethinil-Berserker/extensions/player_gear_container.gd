extends "res://ui/menus/shop/player_gear_container.gd"

# =============================================================================
#  Boutique, inventaire : au lieu de « Armes (1/6) », un joueur qui n'a QUE
#  la hache-démon voit son nom complet (ex. « Faucheuse d'âmes III »), le
#  même que dans sa fiche (get_name_text, qui ajoute le rang).
#  Fonction ORDINAIRE : on appelle la version du jeu avec le point.
# =============================================================================

const ETHBK_EVOLUTION_INVENTAIRE = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")


func _on_weapons_changed() -> void:
	._on_weapons_changed()
	var hache = ETHBK_EVOLUTION_INVENTAIRE.hache(player_index)
	if hache != null and weapons_container.get_element_count() == 1:
		weapons_container.set_label(hache.get_name_text())
