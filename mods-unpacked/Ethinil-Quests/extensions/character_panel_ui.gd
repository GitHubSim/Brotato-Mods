extends "res://ui/menus/ingame/character_panel_ui.gd"

# =============================================================================
#  Panneau du perso (mod Ethinil-Quests) : à côté des objets de départ du
#  perso (la rangée d'icônes que le jeu montre déjà, avec la fiche au
#  survol), on ajoute la QUÊTE du joueur, et ce que sa quête lui donne au
#  départ (ex. la hache-démon maudite). On peut donc survoler la quête dès
#  l'écran du choix de l'arme, ou du Danger.
#
#  Sur l'écran du choix du perso, personne n'a encore de quête : rien ne
#  change.
#  « call_deferred » : on passe APRÈS tous les set_data (le jeu et les
#  autres mods, qui refont parfois cette rangée), à la fin de l'image.
#  Fonction ORDINAIRE : on appelle la version du jeu avec le point.
# =============================================================================


func set_data(p_item_data: ItemParentData, _player_index: int) -> void:
	.set_data(p_item_data, _player_index)
	call_deferred("ethq_montrer_quete", p_item_data, _player_index)


func ethq_montrer_quete(perso, p: int) -> void:
	if not is_inside_tree() or p < 0 or p >= RunData.get_player_count():
		return
	if RunData.players_data[p].current_character != perso:
		return
	var quete = null
	for item in RunData.players_data[p].items:
		if item.has_method("accepte_perso"):
			quete = item
	if quete == null:
		return
	# La rangée actuelle (objets de départ du perso), puis la quête
	var liste = []
	for c in _inventory.get_children():
		if c is InventoryElement and c.item != null and not c.is_queued_for_deletion():
			liste.append(c.item)
	if liste.has(quete):
		return
	liste.append(quete)
	# Ce que la quête donne au départ (ses Conditions « Commence avec… ») :
	# les objets maudits sont montrés maudits, comme le jeu les donnera
	var dlc = ItemService.get_dlc_data_by_id("abyssal_terrors")
	for e in quete.conditions:
		if e == null:
			continue
		var cle = Keys.generate_hash(e.key)
		match e.custom_key:
			"starting_weapon":
				liste.append(ItemService.get_element(ItemService.weapons, cle))
			"starting_item":
				liste.append(ItemService.get_element(ItemService.items, cle))
			"cursed_starting_weapon":
				var arme = ItemService.get_element(ItemService.weapons, cle)
				liste.append(dlc.curse_item(arme, p, true) if dlc != null else arme)
			"cursed_starting_item":
				var objet = ItemService.get_element(ItemService.items, cle)
				liste.append(dlc.curse_item(objet, p, true) if dlc != null else objet)
	_scroll_box_inventory.rect_min_size.x = liste.size() * _scroll_box_inventory.rect_min_size.y
	_inventory.set_elements(liste, false, true)
