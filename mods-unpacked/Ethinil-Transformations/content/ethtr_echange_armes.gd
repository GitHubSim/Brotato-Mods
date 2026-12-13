extends Reference

# =============================================================================
#  Échange d'armes en boutique (bibliothèque Transformations).
#
#  La fusion (ethtr_forme_fusion.gd) lit les armes par slots : « 1,2,3 » =
#  les 3 premières armes de la liste du jeu (RunData, dans l'ordre d'achat).
#  Échanger deux armes dans cette liste = choisir dans quelle arme fusionnée
#  elles iront.
#
#  autorise()  : le perso a-t-il une Fusion avec « Allow Weapon Swap » ?
#  echanger()  : échange deux armes dans la liste du jeu.
#  Utilisé par extensions/item_popup.gd (le bouton « Échanger »).
# =============================================================================

const EFFET_TRANSFORMATION = preload("res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_transformation.gd")
const FUSION = preload("res://mods-unpacked/Ethinil-Transformations/content/formes/ethtr_forme_fusion.gd")


static func autorise(player_index: int) -> bool:
	if player_index < 0 or player_index >= RunData.players_data.size():
		return false
	var perso = RunData.get_player_character(player_index)
	if perso == null:
		return false
	for effet in perso.effects:
		if not effet is EFFET_TRANSFORMATION:
			continue
		for forme in _formes(effet):
			if forme is FUSION and forme.allow_weapon_swap:
				return true
	return false


# Les effets de forme de la transformation ET de ses paliers
static func _formes(effet) -> Array:
	var liste = []
	liste.append_array(effet.form_effects)
	for palier in effet.tiers:
		if palier != null and "form_effects" in palier:
			liste.append_array(palier.form_effects)
	return liste


# true si l'échange a eu lieu. find() compare les objets eux-mêmes : deux
# Couteaux identiques restent bien deux armes distinctes.
static func echanger(player_index: int, arme_a, arme_b) -> bool:
	var armes = RunData.get_player_weapons_ref(player_index)
	var i = armes.find(arme_a)
	var j = armes.find(arme_b)
	if i < 0 or j < 0 or i == j:
		return false
	armes[i] = arme_b
	armes[j] = arme_a
	return true
