extends "res://ui/menus/ingame/upgrades_ui_player_container.gd"

# =============================================================================
#  Écran des améliorations, objet sorti d'une CAISSE : le jeu met l'icône de
#  la Fée / du Cinglé sur le bouton « Prendre » (_update_take_button). On y
#  ajoute nos icônes du Berserker (content/ui/ethbk_icones.gd), après celle
#  du jeu.
#
#  Un bouton n'a qu'UNE icône : on colle celle du jeu et les nôtres en une
#  seule image.
#
#  Fonction ORDINAIRE : on appelle la version du jeu avec le point. Le panneau
#  coop (coop_upgrades_ui_player_container.gd) hérite de ce script : il en
#  profite aussi.
# =============================================================================

const ETHBK_ICONES_CAISSE = preload("res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_icones.gd")


func _update_take_button() -> void:
	._update_take_button()
	var nos_icones = ETHBK_ICONES_CAISSE.pour(_item_data, player_index)
	if nos_icones.empty():
		return
	var elements = []
	if _take_button.icon != null:
		elements.append(_take_button.icon)
	elements.append_array(nos_icones)
	_take_button.icon = ETHBK_ICONES_CAISSE.coller(elements)
