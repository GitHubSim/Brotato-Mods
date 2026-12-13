extends "res://singletons/item_service.gd"

# =============================================================================
#  Petite icône sur le bouton d'achat (boutique) et sur le bouton « Prendre »
#  (caisses) : le jeu s'en sert pour la Fée, le Curieux, le Roi, le Renégat…
#  (get_icon_for_duplicate_shop_item renvoie une Image, ou null).
#
#  Pour 8R0-DR1LL, si le jeu n'a rien à montrer, on montre l'icône de la
#  pièce du mecha que cet objet peut réparer (et seulement si cette pièce
#  n'est pas déjà réparée).
# =============================================================================

const ETHMC_PIECES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")


func get_icon_for_duplicate_shop_item(character: CharacterData, player_items: Array, player_weapons: Array, shop_item: ItemParentData, player_index: int):
	var icone = .get_icon_for_duplicate_shop_item(character, player_items, player_weapons, shop_item, player_index)
	if icone != null:
		return icone
	if ETHMC_PIECES.peut_installer(shop_item, player_index):
		# ATTENTION : le jeu ANNONCE « -> Texture » mais renvoie en vrai
		# une Image (.get_data()), et la boutique et les caisses attendent
		# une Image. On renvoie donc une Image, et on n'écrit PAS de type
		# de retour sur notre fonction, sinon Godot refuse.
		return ETHMC_PIECES.icone(ETHMC_PIECES.piece_de(shop_item, player_index)).get_data()
	return null


# =============================================================================
#  « Améliorer méca » (Primal Dread) sur les armes du mecha :
#   - AVANT le MK4 : interdit. L'arme est remplacée à chaque nouveau stade,
#     l'amélioration serait perdue.
#   - AU MK4 : autorisé. Le mecha est fini, l'arme (Doom Drill MK4) ne
#     changera plus : les pièces mécas servent à l'améliorer, comme pour
#     les autres persos (c'est le jeu qui fait tout).
#  Le menu des armes demande « can_weapon_be_mechanized » avant
#  d'afficher le bouton : en répondant non, le bouton disparaît.
# =============================================================================

const ETHMC_STADES_ARMES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")


func can_weapon_be_mechanized(weapon) -> bool:
	if weapon is WeaponData and ETHMC_STADES_ARMES.IDS_ARMES_MECHA.has(weapon.weapon_id):
		if ethmc_stade_du_proprietaire(weapon) < ETHMC_STADES_ARMES.SEUILS.size():
			return false
	return .can_weapon_be_mechanized(weapon)


# Le stade du joueur qui possède cette arme (on cherche l'arme dans les
# armes de chaque joueur ; -1 si on ne la trouve pas)
func ethmc_stade_du_proprietaire(weapon) -> int:
	for i in RunData.get_player_count():
		if RunData.get_player_weapons_ref(i).has(weapon):
			return ETHMC_STADES_ARMES.stade(i)
	return -1


# =============================================================================
#  Chaque objet tiré pour la boutique (ou une caisse) passe par ici : on y
#  tire au sort s'il porte une pièce méca (démontable), voir ethmc_pieces.gd
# =============================================================================
func apply_item_effect_modifications(item: ItemParentData, player_index: int) -> ItemParentData:
	item = .apply_item_effect_modifications(item, player_index)
	return ETHMC_PIECES.marquer_demontable(item, player_index)
