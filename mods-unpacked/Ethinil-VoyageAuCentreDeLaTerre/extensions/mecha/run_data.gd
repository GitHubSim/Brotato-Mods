extends "res://singletons/run_data.gd"

# =============================================================================
#  Quête 8R0-DR1LL : les objets INSTALLÉS dans le mecha ne comptent pas pour
#  les mécanismes du jeu qui COMPTENT les objets de l'inventaire :
#   - « par objet commun différent » (Roi : -2 PV max ; Rénégat : +10 %
#     dégâts),
#   - « par objet légendaire différent » (Roi : +5 PV max),
#   - « par objet différent » / « par objet en double » (Curieux).
#  Un objet installé reste dans l'inventaire avec ses effets (stats…) : on
#  l'enlève seulement de ces COMPTES. Il ne compte ni en bien ni en mal.
#
#  Le jeu calcule ces nombres dans deux fonctions, qu'on remplace ici quand
#  le joueur a le mecha. Sinon, c'est la version du jeu (avec son cache).
#  Unity : un « override » de deux méthodes d'un singleton.
# =============================================================================

const ETHMC_PIECES_RUN = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")


# Combien de fois chaque objet est installé (my_id -> nombre)
func _ethmc_installes_compte(player_index: int) -> Dictionary:
	var compte = {}
	for piece in ETHMC_PIECES_RUN.installes(player_index):
		for my_id in piece:
			compte[my_id] = compte.get(my_id, 0) + 1
	return compte


# Les objets de l'inventaire SANS les exemplaires installés
func _ethmc_objets_non_installes(player_index: int) -> Array:
	var reste = _ethmc_installes_compte(player_index)
	var objets = []
	for item in get_player_items_ref(player_index):
		if reste.get(item.my_id, 0) > 0:
			reste[item.my_id] -= 1
			continue
		objets.append(item)
	return objets


func get_nb_different_items_of_tier(tier: int, player_index: int, use_cache: = true) -> int:
	if not ETHMC_PIECES_RUN.a_le_mecha(player_index):
		return .get_nb_different_items_of_tier(tier, player_index, use_cache)
	# (même règle que le jeu : on ne compte pas le perso ni la Tumeur)
	var vus = {}
	for item in _ethmc_objets_non_installes(player_index):
		if (item.tier == tier or tier == -1) and not item.my_id.begins_with("character_") and item.my_id != "item_tumor":
			vus[item.my_id_hash] = true
	return vus.size()


func get_duplicate_items_count(player_index: int, use_cache: = true) -> int:
	if not ETHMC_PIECES_RUN.a_le_mecha(player_index):
		return .get_duplicate_items_count(player_index, use_cache)
	# (même calcul que le jeu, objets installés retirés)
	var doubles = 0
	var vus = {}
	for item in _ethmc_objets_non_installes(player_index):
		if vus.has(item.my_id_hash):
			doubles += 1
		else:
			vus[item.my_id_hash] = true
	for weapon in get_player_weapons(player_index):
		if vus.has(weapon.weapon_id_hash):
			doubles += 1
		else:
			vus[weapon.weapon_id_hash] = true
	return doubles
