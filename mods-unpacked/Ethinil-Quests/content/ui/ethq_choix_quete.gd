extends "res://ui/menus/run/base_selection.gd"

# =============================================================================
#  ÉCRAN DU CHOIX DE LA QUÊTE (mod Ethinil-Quests), entre le choix du perso
#  et le choix de l'arme.
#
#  La scène (ethq_choix_quete.tscn) est une scène HÉRITÉE de celle du choix
#  de l'arme du jeu : mêmes cartes, mêmes panneaux de description, même coop
#  (chaque joueur a sa rangée, sa manette, son panneau). On change seulement
#  le script de la racine. Unity : un « Prefab Variant » avec un autre
#  script.
#
#  On hérite de BaseSelection (le script commun des écrans de choix), PAS
#  de WeaponSelection : d'autres mods modifient le choix de l'arme (le
#  Berserker…), leurs règles ne doivent pas s'appliquer ici.
#
#  Chaque joueur choisit UNE carte : « Aucune quête », « ? » (une quête au
#  hasard, comme pour les persos et les armes), ou une quête que son
#  perso a le droit de prendre (Excluded Characters).
#  Quand tout le monde a choisi : la quête est donnée (un objet), puis on
#  continue vers l'écran que le jeu voulait ouvrir (le choix de l'arme ou
#  du Danger), ou directement le Danger si la quête impose son arme.
# =============================================================================

const ETHQ_SUIVI = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_suivi.gd")
const ETHQ_AUCUNE = preload("res://mods-unpacked/Ethinil-Quests/content/quetes/ethq_aucune.tres")
const ETHQ_META_SUITE = "ethq_suite"   # l'écran que le jeu voulait ouvrir
const ETHQ_CADRE_EPIQUE = preload("res://mods-unpacked/Ethinil-Quests/content/ui/ethq_cadre_epique.shader")
const ETHQ_ETOILE = preload("res://mods-unpacked/Ethinil-Quests/content/icones/ethq_etoile.png")

var _ethq_choix = [null, null, null, null]

onready var _back_button: Button = $"%BackButton"
onready var _character_panel = $"%CharacterPanelUI"
onready var _item_set_bar: Control = $"%ItemSetBar"


# Godot 3 : le _ready de BaseSelection est appelé d'abord (il remplit les
# cartes), puis celui-ci (pas de « . »)
func _ready() -> void:
	RunData.menu_selection_back = false
	# On (re)choisit : on retire les quêtes déjà données (retour en arrière)
	# et on oublie l'avancement
	ETHQ_SUIVI.retirer_les_quetes()
	ETHQ_SUIVI.oublier_tout()
	_character_panel.set_data(RunData.players_data[0].current_character, 0)
	_character_panel.visible = not RunData.is_coop_run
	_item_set_bar.hide()
	_background.texture = ZoneService.get_zone_data(RunData.current_zone).ui_background
	var inventories = _get_inventories()
	var colonnes = 16 if RunData.get_player_count() > 1 else inventories[0].columns
	for i in inventories.size():
		var inventory = inventories[i]
		inventory.columns = int(colonnes / max(1, RunData.get_player_count()))
		ethq_ranger_cartes(inventory, i)
		inventory.queue_set_focus_neighbours()


# Le jeu met la carte « ? » en premier. On veut « Aucune quête » d'abord,
# puis « ? » : on déplace la carte « ? » en 2e position (move_child change
# l'ordre des enfants, donc l'ordre d'affichage dans la grille).
# Arrivée « neuve » (pas un retour en arrière) : le jeu a mis le curseur
# sur la 1re carte, c'est-à-dire « ? » ; on le remet sur « Aucune quête ».
var _ethq_retour_focus = [false, false, false, false]


func _enter_tree() -> void:
	for p in RunData.get_player_count():
		_ethq_retour_focus[p] = Utils.last_elt_selected[p] != null


func ethq_ranger_cartes(inventory, player_index: int) -> void:
	ethq_encadrer_epiques(inventory)
	ethq_marquer_personnelles(inventory, player_index)
	ethq_griser_interdites(inventory, player_index)
	if inventory.get_child_count() < 2:
		return
	var premiere = inventory.get_child(0)
	if not premiere.is_random:
		return
	inventory.move_child(premiere, 1)
	# Sa QUÊTE PERSONNELLE (Owner Characters) juste après : 3e position
	ethq_avancer_personnelles(inventory, player_index)
	if player_index < RunData.get_player_count() and not _ethq_retour_focus[player_index]:
		Utils.call_deferred("focus_player_control", inventory.get_child(0), player_index)


# Quête PRÉVUE pour le perso de ce joueur (« Owner Characters ») : une
# petite ÉTOILE dorée « sa quête favorite » en haut à droite de la carte
# (17/12 : seulement l'étoile, plus la tête du perso). Une TextureRect
# posée PAR-DESSUS la carte (enfant de la carte), qui ne bloque pas la
# souris.
const ETHQ_TAILLE_ETOILE = 0.34   # part de la taille de la carte


func ethq_marquer_personnelles(inventory, player_index: int) -> void:
	if player_index >= RunData.get_player_count():
		return
	var perso = RunData.get_player_character(player_index)
	if perso == null:
		return
	for carte in inventory.get_children():
		if not carte is InventoryElement or carte.item == null:
			continue
		if not ethq_pour_ce_perso(carte.item, "owner_characters", perso):
			continue
		var t_etoile = inventory.element_size * ETHQ_TAILLE_ETOILE
		var etoile = TextureRect.new()
		etoile.texture = ETHQ_ETOILE
		etoile.expand = true
		etoile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		etoile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		etoile.rect_size = t_etoile
		etoile.rect_position = Vector2(inventory.element_size.x - t_etoile.x - 2, 2)
		carte.add_child(etoile)


# QUÊTE ÉPIQUE (case « Epic ») : un cadre doré animé autour de la carte.
# Un ColorRect de la taille de la carte avec un shader qui ne dessine QUE
# le contour (ethq_cadre_epique.shader) : le fond et l'icône restent
# visibles. Un matériau par carte (la taille est donnée au shader).
# Seulement sur cet écran : en partie, la quête a sa case normale.
func ethq_encadrer_epiques(inventory) -> void:
	for carte in inventory.get_children():
		if not carte is InventoryElement or carte.item == null or not carte.item.get("epic"):
			continue
		var materiau = ShaderMaterial.new()
		materiau.shader = ETHQ_CADRE_EPIQUE
		materiau.set_shader_param("taille", inventory.element_size)
		var cadre = ColorRect.new()
		cadre.material = materiau
		cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cadre.rect_size = inventory.element_size
		carte.add_child(cadre)


# Le perso est-il dans cette liste de la quête (« owner_characters ») ? get() rend null si la carte n'est pas une
# quête (« Aucune quête », « ? »).
func ethq_pour_ce_perso(quete, liste: String, perso) -> bool:
	var ids = quete.get(liste) if quete != null else null
	return ids != null and perso != null and ids.has(perso.my_id)


# Place les quêtes personnelles de ce perso juste après « Aucune » et « ? »
func ethq_avancer_personnelles(inventory, player_index: int) -> void:
	if player_index >= RunData.get_player_count():
		return
	var perso = RunData.get_player_character(player_index)
	var place = 2
	for carte in inventory.get_children():
		if carte is InventoryElement and ethq_pour_ce_perso(carte.item, "owner_characters", perso):
			inventory.move_child(carte, place)
			place += 1


# Quête que le perso de ce joueur ne peut pas faire (Excluded Characters) :
# carte grisée comme les éléments verrouillés du jeu
func ethq_interdite(quete, player_index: int) -> bool:
	if quete == null or not quete.has_method("accepte_perso") or player_index >= RunData.get_player_count():
		return false
	return not quete.accepte_perso(RunData.get_player_character(player_index))


func ethq_griser_interdites(inventory, player_index: int) -> void:
	for carte in inventory.get_children():
		if carte is InventoryElement and ethq_interdite(carte.item, player_index):
			carte._icon.modulate = DISABLED_ICON_MODULATE


func _on_BackButton_pressed():
	_manage_back()


# Toutes les cartes sont « débloquées »
func _get_unlocked_elements(player_index: int) -> Array:
	var ids = []
	for q in _get_all_possible_elements(player_index):
		ids.append(q.my_id_hash)
	return ids


func _get_all_possible_elements(player_index: int) -> Array:
	var perso = RunData.get_player_character(player_index)
	if ETHQ_AUCUNE.my_id_hash == Keys.empty_hash:
		ETHQ_AUCUNE._generate_hashes()
	# Toutes les quêtes sont montrées, même celles que ce perso ne peut pas
	# faire : leur carte est grisée et ne se choisit pas (voir plus bas), et
	# leur fiche dit qui est exclu
	var liste = [ETHQ_AUCUNE]
	liste.append_array(ethq_toutes_les_quetes())
	return liste


static func ethq_toutes_les_quetes() -> Array:
	var liste = []
	for item in ItemService.items:
		if item.has_method("accepte_perso"):
			liste.append(item)
	return liste


func _is_locked_elements_displayed() -> bool:
	return false


func _get_locked_panels() -> Array:
	return []


func _update_locked_panel(_element: InventoryElement, _player_index: int) -> void:
	pass


# Les cartes sont dans des « ScrollInventory » : on rend l'inventaire qu'ils
# contiennent (comme l'écran du choix de l'arme)
func _get_inventories() -> Array:
	var inventories = []
	for container in _get_inventory_containers():
		inventories.push_back(container.inventory)
	return inventories


func _get_wheel_descriptions() -> Array:
	return [_get_panels()[0].get_description_scroll()]


func _get_wheel_grid() -> ScrollContainer:
	return _get_inventory_containers()[0] as ScrollContainer


# Passer sur une autre carte annule le choix (comme le choix de l'arme)
func _on_element_focused(element: InventoryElement, inventory_player_index: int, displayPanelData: bool = true) -> void:
	._on_element_focused(element, inventory_player_index, displayPanelData)
	var player_index = FocusEmulatorSignal.get_player_index(element)
	if player_index >= 0:
		_clear_selected_element(player_index)


func _on_element_pressed(element: InventoryElement, inventory_player_index: int) -> void:
	if _has_player_selected[inventory_player_index]:
		return
	var choix = null
	if element.is_random:
		# La carte « ? » (comme pour les persos et les armes) : une vraie
		# quête au hasard parmi celles de CE joueur (jamais « Aucune quête »)
		var possibles = []
		for q in displayed_elements[inventory_player_index]:
			if not q.is_locked and q.my_id != ETHQ_AUCUNE.my_id and not ethq_interdite(q, inventory_player_index):
				possibles.push_back(q)
		if possibles.empty():
			return
		choix = Utils.get_rand_element(possibles)
	elif element.is_special:
		return
	elif ethq_interdite(element.item, inventory_player_index):
		# Grisée : on la lit, on ne la prend pas
		return
	else:
		choix = element.item
	_ethq_choix[inventory_player_index] = choix
	_set_selected_element(inventory_player_index)


# Si c'est B qui retire le « prêt » d'un joueur, on ignore le relâchement
# de B : sinon il ferait AUSSI revenir en arrière (voir plus bas).
func _clear_selected_element(player_index: int) -> void:
	if player_index < _has_player_selected.size() and _has_player_selected[player_index] and Input.is_action_pressed("ui_cancel"):
		_ignore_next_cancel_release = true
	_ethq_choix[player_index] = null
	._clear_selected_element(player_index)


# B = Retour au choix du perso, en coop aussi (le jeu : seulement en solo)
func _can_go_back_with_ui_cancel() -> bool:
	return true


func _on_selections_completed() -> void:
	var choix = []
	var tous_sautent = true
	for p in RunData.get_player_count():
		var q = _ethq_choix[p]
		var vraie = q != null and q.my_id != ETHQ_AUCUNE.my_id
		choix.append(q.my_id if vraie else "")
		if vraie:
			# Retrouver la VRAIE quête (les cartes affichent des copies)
			for item in ItemService.items:
				if item.my_id == q.my_id:
					ETHQ_SUIVI.commencer(item, p)
					tous_sautent = tous_sautent and item.skip_weapon_selection
		else:
			tous_sautent = false
	RunData.set_meta(ETHQ_SUIVI.META_CHOIX, choix)

	var suite = RunData.get_meta(ETHQ_META_SUITE) if RunData.has_meta(ETHQ_META_SUITE) else MenuData.weapon_selection_scene
	if suite == MenuData.weapon_selection_scene and tous_sautent:
		RunData.add_starting_items_and_weapons()
		suite = MenuData.difficulty_selection_scene
	_change_scene(suite)


# Retour : comme le choix de l'arme du jeu, on revient au choix du perso
func _go_back() -> void:
	for player_index in RunData.get_player_count():
		var character = RunData.get_player_character(player_index)
		Utils.last_elt_selected[player_index] = character
		RunData.remove_character(character, player_index)
	RunData.revert_all_selections()
	RunData.menu_selection_back = true
	_change_scene(MenuData.character_selection_scene)
