extends "res://ui/menus/run/difficulty_selection/difficulty_selection.gd"

# =============================================================================
#  Choix du Danger (mod Ethinil-Quests). B = Retour, aussi en coop.
#  Le bouton Retour du jeu remet
#  toutes les patates à zéro (RunData.revert_all_selections), quête
#  comprise.
#   - Si le jeu retourne au choix de l'arme : on redonne à chacun sa quête
#     (avancement à zéro), l'écran de l'arme en a besoin (armes imposées).
#   - Si tous les joueurs ont une quête qui impose son arme, ou si le jeu
#     voulait retourner au choix du perso : on va au choix de la QUÊTE, en
#     gardant les persos.
# =============================================================================

const ETHQ_SUIVI_DANGER = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_suivi.gd")
const ETHQ_ECRAN_QUETE_DANGER = "res://mods-unpacked/Ethinil-Quests/content/ui/ethq_choix_quete.tscn"


# B = Retour, en coop aussi (le jeu : seulement en solo). Si B vient de
# retirer un choix, on ignore son relâchement.
func _can_go_back_with_ui_cancel() -> bool:
	return true


func _clear_selected_element(player_index: int) -> void:
	if player_index < _has_player_selected.size() and _has_player_selected[player_index] and Input.is_action_pressed("ui_cancel"):
		_ignore_next_cancel_release = true
	._clear_selected_element(player_index)


func _go_back() -> void:
	if not RunData.has_meta("ethq_suite"):
		._go_back()
		return
	var tous_sautent = ETHQ_SUIVI_DANGER.tous_sautent_les_armes()
	if RunData.some_player_has_weapon_slots() and not tous_sautent:
		# Le jeu remet à zéro, rend les persos et va au choix de l'arme
		._go_back()
		ETHQ_SUIVI_DANGER.redonner_les_quetes()
		return
	# Au choix de la quête, persos gardés
	RunData.menu_selection_back = true
	var persos = []
	for player_index in RunData.get_player_count():
		persos.push_back(RunData.get_player_character(player_index))
	RunData.revert_all_selections()
	for player_index in persos.size():
		RunData.add_character(persos[player_index], player_index)
	_change_scene(ETHQ_ECRAN_QUETE_DANGER)
