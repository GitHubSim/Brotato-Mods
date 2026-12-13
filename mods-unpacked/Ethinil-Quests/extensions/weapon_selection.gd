extends "res://ui/menus/run/weapon_selection.gd"

# =============================================================================
#  Choix de l'arme (mod Ethinil-Quests).
#
#  1. QUÊTE QUI IMPOSE SON ARME (« Skip Weapon Selection », ex. la
#     hache-démon) : ce joueur n'a rien à choisir. Comme le jeu pour un
#     perso sans emplacement d'arme, on montre sa fiche à la place de la
#     grille et on le marque « prêt ». Son arme arrive par les effets de sa
#     quête (« Commence avec… »), que le jeu applique à la fin de l'écran
#     (RunData.add_starting_items_and_weapons).
#     Si TOUS les joueurs sont dans ce cas, l'écran du choix de la quête
#     saute directement au Danger : on n'arrive ici qu'en revenant du
#     Danger, et on remonte alors au choix de la quête.
#  2. RETOUR : on revient au choix de la QUÊTE (pas du perso). Le perso est
#     gardé ; l'écran de la quête retire lui-même les quêtes déjà données.
#  3. COOP : le jeu cache ici le panneau du perso (où l'on voit la quête en
#     solo). On ajoute donc, AU-DESSUS de la grille d'armes de chaque
#     joueur, une petite rangée à part : la carte de sa quête, avec le mot
#     « Quête ». Elle est dans la zone de SA manette (on y monte depuis la
#     première rangée d'armes) : en passant dessus, sa fiche s'affiche dans
#     son panneau, comme une arme. Elle ne se choisit pas.
#  4. B (Annuler) = Retour, aussi en coop (le jeu ne le permet qu'en solo).
#     Si B sert d'abord à annuler un choix (« prêt » retiré), il ne fait
#     que ça : son relâchement est ignoré.
#
#  Fonctions ORDINAIRES : on appelle la version du jeu avec le point.
#  _enter_tree / _ready : Godot 3 appelle aussi celles
#  du jeu (d'abord), puis les nôtres.
# =============================================================================

const ETHQ_SUIVI_ARMES = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_suivi.gd")
const ETHQ_ECRAN_QUETE = "res://mods-unpacked/Ethinil-Quests/content/ui/ethq_choix_quete.tscn"

# Arrivé ici par le bouton Retour (Danger -> ici) ? Lu dans _enter_tree,
# car le _ready du jeu remet ce drapeau à false.
var ethq_retour: bool = false


func _enter_tree() -> void:
	ethq_retour = RunData.menu_selection_back


func _ready() -> void:
	if not RunData.has_meta("ethq_suite"):
		return
	if RunData.is_coop_run:
		ethq_cartes_quetes()
	if ethq_retour and ETHQ_SUIVI_ARMES.tous_sautent_les_armes():
		call_deferred("_go_back")
		return
	for player_index in RunData.get_player_count():
		if ETHQ_SUIVI_ARMES.saute_les_armes(player_index):
			call_deferred("ethq_valider_sans_choix", player_index)


# ---------------------------------------------------- LA QUÊTE EN COOP ---

# La zone de la manette d'un joueur, c'est sa « ScrollInventory » (un
# ScrollContainer, qui ne range qu'UN enfant : la grille). On glisse donc
# une boîte verticale entre les deux : [ rangée de la quête ] puis
# [ la grille d'armes ]. Tout reste dans la zone du joueur, la manette y
# accède en montant depuis la 1re rangée d'armes.
# Unity : insérer un Vertical Layout Group au-dessus d'une Grid Layout.
const ETHQ_SCENE_INVENTAIRE = preload("res://ui/menus/shop/inventory.tscn")


func ethq_cartes_quetes() -> void:
	var conteneurs = _get_inventory_containers()
	for p in min(RunData.get_player_count(), conteneurs.size()):
		var quete = null
		for item in RunData.players_data[p].items:
			if item.has_method("accepte_perso"):
				quete = item
		if quete == null:
			continue
		var zone = conteneurs[p]
		var grille = zone.inventory
		var boite = VBoxContainer.new()
		boite.add_constant_override("separation", 12)
		var rangee = HBoxContainer.new()
		rangee.add_constant_override("separation", 10)
		# Une mini-grille d'UNE carte (la scène d'inventaire du jeu) : même
		# carte, même focus, mêmes signaux que les armes
		var carte = ETHQ_SCENE_INVENTAIRE.instance()
		carte.columns = 1
		carte.player_index = p
		rangee.add_child(carte)
		# 28/11 : pas de mot « Quête » à côté, l'icône se suffit à elle-même
		zone.remove_child(grille)
		boite.add_child(rangee)
		boite.add_child(grille)
		zone.add_child(boite)
		carte.set_elements([quete], false, true)
		carte.mouse_focus_enabled = not RunData.is_coop_run
		var _e = carte.connect("element_pressed", self, "_on_element_pressed", [p])
		_e = carte.connect("element_hovered", self, "_on_element_hovered", [p])
		_e = carte.connect("element_focused", self, "_on_element_focused", [p])


# La carte de la quête se regarde, elle ne se choisit pas
func _on_element_pressed(element: InventoryElement, inventory_player_index: int) -> void:
	if element.item != null and element.item.has_method("accepte_perso"):
		return
	._on_element_pressed(element, inventory_player_index)


# ------------------------------------------------------- SANS CHOIX ---

func ethq_valider_sans_choix(player_index: int) -> void:
	var panel = _get_panels()[player_index]
	panel.set_data(RunData.get_player_character(player_index), player_index)
	panel.show()
	_set_selected_element(player_index)


func ethq_sans_choix(player_index: int) -> bool:
	if player_index < 0 or player_index >= RunData.get_player_count():
		return false
	return ETHQ_SUIVI_ARMES.saute_les_armes(player_index)


# Un joueur sans choix reste « prêt » (il n'a pas de grille pour se
# re-valider) : son B va donc directement au Retour.
# Les autres : si c'est B qui retire leur « prêt », on ignore le
# relâchement de B (sinon il ferait AUSSI revenir en arrière).
func _clear_selected_element(player_index: int) -> void:
	if ethq_sans_choix(player_index):
		return
	if player_index < _has_player_selected.size() and _has_player_selected[player_index] and Input.is_action_pressed("ui_cancel"):
		_ignore_next_cancel_release = true
	._clear_selected_element(player_index)


# ---------------------------------------------------------- RETOUR ---

# B = Retour, en coop aussi (le jeu : seulement en solo)
func _can_go_back_with_ui_cancel() -> bool:
	return true


func _go_back() -> void:
	if not RunData.has_meta("ethq_suite"):
		._go_back()
		return
	ETHQ_SUIVI_ARMES.retirer_les_quetes()
	RunData.menu_selection_back = true
	_change_scene(ETHQ_ECRAN_QUETE)
