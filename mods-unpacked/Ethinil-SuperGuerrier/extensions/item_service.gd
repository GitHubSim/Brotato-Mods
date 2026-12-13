extends "res://singletons/item_service.gd"

# =============================================================================
#  Extension de ItemService (le singleton qui choisit ce que propose la
#  boutique) pour le Super Guerrier : son arme favorite (effet
#  ethsg_effet_arme_favorite.gd) sort plus souvent.
#
#  _get_rand_item_for_wave() tire UN élément pour UNE case de la boutique.
#  On laisse le jeu (et les autres mods) faire leur tirage normal, puis, si
#  c'est une arme d'un rang où l'arme favorite existe, on la remplace par
#  celle-ci avec la probabilité « Chance ».
#
#  Fonction ORDINAIRE : on appelle d'abord la version d'avant avec le point.
#  Tout ce qu'on ajoute commence par « ethsg_ » (Transformations étend aussi
#  ItemService).
# =============================================================================

const ETHSG_ARME_FAVORITE = preload("res://mods-unpacked/Ethinil-SuperGuerrier/content/boutique/ethsg_effet_arme_favorite.gd")


func _get_rand_item_for_wave(wave: int, player_index: int, type: int, args: GetRandItemForWaveArgs) -> ItemParentData:
	var elt = ._get_rand_item_for_wave(wave, player_index, type, args)
	if type != TierData.WEAPONS or elt == null:
		return elt
	var perso = RunData.get_player_character(player_index)
	if perso == null:
		return elt
	for effet in perso.effects:
		if not (effet is ETHSG_ARME_FAVORITE):
			continue
		if elt.get("weapon_id") == effet.weapon_id or randf() >= effet.chance:
			continue
		var favorite = _ethsg_arme_du_rang(effet.weapon_id, elt.tier, player_index)
		if favorite == null:
			continue
		if args.skip_item_effect_modifications:
			return favorite
		return apply_item_effect_modifications(favorite, player_index)
	return elt


# L'arme « weapon_id » de ce rang (null si elle n'existe pas à ce rang ou si
# le joueur l'a bannie)
func _ethsg_arme_du_rang(weapon_id: String, rang: int, player_index: int):
	var bannis = RunData.players_data[player_index].banned_items
	for arme in get_weapons():
		if arme.weapon_id != weapon_id or arme.tier != rang:
			continue
		if bannis.has(arme.my_id) or bannis.has(arme.my_id_hash):
			return null
		return arme
	return null
