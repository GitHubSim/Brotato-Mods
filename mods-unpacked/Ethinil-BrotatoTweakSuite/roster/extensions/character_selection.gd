extends "res://ui/menus/run/character_selection.gd"

# =============================================================================
#  Module Roster (préfixe ethro_) sur l'écran de choix du perso.
#
#  1. Une case « Cacher grisés » dans le panneau d'options en haut à
#     droite, sous « Coop » (même police et même style que les cases du jeu).
#  2. Quel perso est désactivé ? La règle du jeu (_get_item_disabled_update :
#     son « required_item_set » est coupé), plus :
#       - Vanilla décoché → les persos du jeu de base ;
#       - case cochée → aussi les persos dont l'extension qui les CONTIENT
#         est coupée.
#  3. Case décochée : le jeu les GRISE (comme d'habitude).
#     Case cochée : ils ne sont même pas créés dans la grille
#     (_get_displayed_elements), donc ni visibles, ni dans le « ? » au hasard,
#     ni sur le chemin de la manette.
#  4. Quand on coche / décoche une extension (signal item_sets_changed) ou la
#     case, on reconstruit la grille.
# =============================================================================

const ETHRO = preload("res://mods-unpacked/Ethinil-BrotatoTweakSuite/roster/ethro_roster.gd")

var _ethro_case: CheckButton = null


func _ready() -> void:
	ethro_ajouter_case()


# ---------------------------------------------------------------- LA CASE ---

func ethro_ajouter_case() -> void:
	var case = CheckButton.new()
	case.name = "EthroMasquerButton"
	case.text = "ETHRO_MASQUER"
	case.clip_text = true
	# Même police et même style que la case « Sans fin » du jeu
	case.add_font_override("font", _endless_button.get_font("font"))
	case.add_stylebox_override("hover_pressed", _endless_button.get_stylebox("hover_pressed"))
	case.pressed = ETHRO.masquer_actif()
	_run_options_panel_content.add_child(case)
	_run_options_panel_content.move_child(case, _coop_button.get_index() + 1)
	var _e = case.connect("toggled", self, "_ethro_on_masquer_toggled")
	_ethro_case = case


func _ethro_on_masquer_toggled(coche: bool) -> void:
	ETHRO.regler_masquer(coche)
	ethro_reconstruire()
	# Version du jeu : regrise, retire un choix devenu impossible, etc.
	._on_item_sets_changed()


# ----------------------------------------------------- QUI EST DÉSACTIVÉ ---

func _get_item_disabled_update(item: ItemParentData) -> UpdateData:
	var extension = ._get_item_disabled_update(item)
	if extension != null or not item is CharacterData:
		return extension
	return ETHRO.extension_coupee(item, ETHRO.masquer_actif())


# Liste des cases de la grille : sans les persos désactivés si on masque
func _get_displayed_elements(possible_elements: Array, unlocked_elements: Array) -> Array:
	var liste = ._get_displayed_elements(possible_elements, unlocked_elements)
	if not ETHRO.masquer_actif():
		return liste
	var gardes = []
	for element in liste:
		if element is CharacterData and _get_item_disabled_update(element) != null:
			continue
		gardes.push_back(element)
	return gardes


# Une extension a été cochée / décochée (barre X ou menu des extensions)
func _on_item_sets_changed() -> void:
	if ETHRO.masquer_actif():
		ethro_reconstruire()
	._on_item_sets_changed()


# ------------------------------------------------------ REFAIRE LA GRILLE ---
# Mêmes étapes que _set_base_ui_player_count() du jeu, pour chaque joueur
# dont la grille est affichée.
func ethro_reconstruire() -> void:
	var inventaires = _get_inventories()
	for i in inventaires.size():
		var inventaire = inventaires[i]
		if not inventaire.visible:
			continue

		# Ce joueur était-il sur une case de SA grille ? (elle va disparaître)
		var focus = Utils.get_player_focused_control(self, i)
		var etait_dans_la_grille = focus != null and inventaire.is_a_parent_of(focus)

		# Le jeu garde des références vers des cases de la grille : elles vont
		# être détruites, on les oublie (sinon plantage « previously freed
		# instance » : __restore_player0_element est rempli quand on passe
		# par le bouton Coop, puis relu en revenant dans la grille).
		if __restore_player0_element != null and (not is_instance_valid(__restore_player0_element) or inventaire.is_a_parent_of(__restore_player0_element)):
			__restore_player0_element = null
		var dernier = _latest_focused_element[i]
		if dernier != null and (not is_instance_valid(dernier) or inventaire.is_a_parent_of(dernier)):
			_latest_focused_element[i] = null

		var possibles = _get_all_possible_elements(i)
		displayed_elements[i] = _get_displayed_elements(possibles, _get_unlocked_elements(i))
		inventaire.clear_elements()
		if possibles.size() > 1 and add_random_element:
			inventaire.add_special_element(random_icon, true)
		inventaire.set_elements(displayed_elements[i], false, false)

		if etait_dans_la_grille and inventaire.get_child_count() > 0:
			Utils.call_deferred("focus_player_control", inventaire.get_child(0), i)
