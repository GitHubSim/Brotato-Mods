extends "res://ui/menus/ingame/character_panel_ui.gd"

# =============================================================================
#  Choix du perso en COOP : le panneau de chaque joueur montre la patate
#  animée et, juste à côté, ses objets de départ (lus dans les effets
#  « Commence avec » : la hache, Insanity, Scar). La patate du Berserker,
#  avec son armure, déborde sur la première case : on la décale vers la
#  gauche et un peu vers le bas.
#
#  On décale « CharacterAnimation », un Node2D : les conteneurs (Box,
#  Grid…) ne replacent que les Control, jamais un Node2D, donc notre
#  décalage n'est pas écrasé à la mise en page suivante.
#  Seulement dans la mise en page étroite de la coop (une colonne,
#  _small(true) du jeu) : en solo, la patate a sa propre colonne.
#
#  Attention : _small() du jeu REMET la hauteur de la patate (y = -17.6 en
#  coop, -46.8 en solo). On réapplique donc notre décalage après set_data
#  ET après _small, quel que soit l'ordre dans lequel le jeu les appelle.
# =============================================================================

const ETHBK_ID_PERSO_PANNEAU = "character_ethbk_berserker"
# Décalage de la patate, en pixels du panneau : x négatif = gauche,
# y positif = bas. À ajuster ici si besoin.
const ETHBK_DECALAGE_PATATE = Vector2(-95.0, 14.0)
# Hauteurs d'origine du jeu (voir _small dans character_panel_ui.gd)
const ETHBK_Y_ETROIT = -17.6
const ETHBK_Y_LARGE = -46.8

var ethbk_est_berserker = false


func set_data(p_item_data: ItemParentData, _player_index: int) -> void:
	.set_data(p_item_data, _player_index)
	ethbk_est_berserker = p_item_data != null and p_item_data.my_id == ETHBK_ID_PERSO_PANNEAU
	ethbk_placer_patate()
	if ethbk_est_berserker:
		ethbk_objets_maudits_en_apercu(p_item_data, _player_index)


# Le jeu montre les objets de départ dans leur version NORMALE, même ceux
# qu'il maudira au lancement de la partie (« cursed_starting_weapon »). Pour
# le Berserker, on montre la hache-démon déjà maudite : on refait la liste
# du jeu (même ordre), en maudissant ces objets-là avec la vraie fonction
# du DLC, SANS hasard (comme le jeu au départ : puissance fixe de 40 %).
# L'aperçu est donc exactement l'arme que le joueur aura en main.
func ethbk_objets_maudits_en_apercu(p_item_data, p_player_index: int) -> void:
	var dlc = ItemService.get_dlc_data_by_id("abyssal_terrors")
	if dlc == null:
		return
	var liste = []
	for effect in p_item_data.effects:
		match effect.custom_key_hash:
			Keys.starting_weapon_hash:
				liste.append(ItemService.get_element(ItemService.weapons, effect.key_hash))
			Keys.starting_item_hash:
				liste.append(ItemService.get_element(ItemService.items, effect.key_hash))
			Keys.cursed_starting_item_hash:
				liste.append(dlc.curse_item(ItemService.get_element(ItemService.items, effect.key_hash), p_player_index, true))
			Keys.cursed_starting_weapon_hash:
				liste.append(dlc.curse_item(ItemService.get_element(ItemService.weapons, effect.key_hash), p_player_index, true))
	_inventory.set_elements(liste, false, true)
	apply_objects_display(liste, p_item_data)


func _small(small):
	._small(small)
	ethbk_placer_patate()


func ethbk_placer_patate() -> void:
	var etroit = _character_infos_container.columns == 1
	var y_jeu = ETHBK_Y_ETROIT if etroit else ETHBK_Y_LARGE
	if etroit and ethbk_est_berserker:
		_characterAnimation.position = Vector2(ETHBK_DECALAGE_PATATE.x, y_jeu + ETHBK_DECALAGE_PATATE.y)
	else:
		_characterAnimation.position = Vector2(0.0, y_jeu)
