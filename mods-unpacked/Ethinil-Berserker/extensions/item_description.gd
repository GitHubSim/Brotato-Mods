extends "res://ui/menus/shop/item_description.gd"

# =============================================================================
#  Fiche d'un objet / d'une arme (boutique, menu pause, codex…).
#
#  Comme pour les cases d'inventaire (extensions/inventory_element.gd) : la
#  Faucheuse d'âmes APAISÉE (stade 5, plus maudite) a un fond DORÉ animé
#  autour de son icône. Du stade 1 au 4 (maudite), rien de plus que l'effet
#  maudit du jeu (la flamme mauve).
# =============================================================================

const ETHBK_ID_HACHE_FICHE = "weapon_ethbk_soulreaver"
const ETHBK_FOND_DORE_FICHE = preload("res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_fond_dore.gd")


func set_item(item_data: ItemParentData, player_index: int, item_count: = 1) -> void:
	# Effet « Classe ajoutée » (ex. Lame) : affichée sous le nom de l'arme,
	# le temps que le jeu écrive la fiche (voir RunData.ethbk_ajouter_classes)
	var ajouts = []
	if item_data is WeaponData:
		ajouts = RunData.ethbk_ajouter_classes(item_data, player_index)
	.set_item(item_data, player_index, item_count)
	RunData.ethbk_retirer_classes(ajouts)
	# Le NOM : le jeu ajoute un chiffre romain selon le tier de l'arme
	# (weapon_data.gd, get_name_text : tier 0 = rien, 1 = II … 3 = IV). Les
	# stades 4 et 5 ont tous les deux le tier 3 (légendaire) : le stade 5
	# s'afficherait « IV ». On réécrit le nom avec « V ».
	# begins_with : une hache mécanisée peut avoir un identifiant allongé.
	if item_data is WeaponData and item_data.weapon_id == ETHBK_ID_HACHE_FICHE and item_data.my_id.begins_with(ETHBK_ID_HACHE_FICHE + "_5"):
		_name.text = tr(item_data.name) + " V"
	if icon_panel == null:
		return
	# La fiche sert aussi pour les autres objets : on retire d'abord
	ETHBK_FOND_DORE_FICHE.retirer(icon_panel)
	if not (item_data is WeaponData and item_data.weapon_id == ETHBK_ID_HACHE_FICHE and item_data.my_id == ETHBK_ID_HACHE_FICHE + "_5"):
		return
	# Le fond du jeu devient transparent : c'est le shader qui dessine l'or
	var style = icon_panel.get_stylebox("panel").duplicate()
	if style is StyleBoxFlat:
		style.bg_color.a = 0.0
		icon_panel.add_stylebox_override("panel", style)
	ETHBK_FOND_DORE_FICHE.poser(icon_panel)
