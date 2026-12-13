extends "res://ui/menus/shop/item_popup.gd"

# =============================================================================
#  Bouton « Échanger » dans la bulle d'une arme, en boutique (bibliothèque
#  Transformations). Visible seulement si le perso a une Fusion avec la case
#  « Allow Weapon Swap » (voir content/ethtr_echange_armes.gd).
#
#  Déroulement (souris ou manette) :
#    1. on clique sur une arme, puis sur « Échanger » : la bulle se ferme,
#       l'arme reste teintée (c'est la 1re arme choisie) ;
#    2. on clique sur une 2e arme : les deux échangent leur place dans la
#       liste du jeu, la rangée d'armes est redessinée ;
#       recliquer sur la 1re arme annule l'échange (et ouvre sa bulle).
#
#  Le bouton est une COPIE du bouton Annuler (même style), créée par le code.
#  Le jeu, puis les autres mods (Berserker, VACDLT), règlent leurs boutons
#  dans _update_button_visibilities : on règle le nôtre après eux.
# =============================================================================

const ETHTR_ECHANGE = preload("res://mods-unpacked/Ethinil-Transformations/content/ethtr_echange_armes.gd")
# Teinte de la 1re arme choisie, en attendant la 2e
const ETHTR_TEINTE_SOURCE = Color(1.0, 0.8, 0.35, 1.0)

var _ethtr_bouton_echange: Button = null
# 1re arme choisie (null = pas d'échange en cours)
var _ethtr_source = null


# Fonction « automatique » de Godot : PAS de ._ready() (celle du jeu tourne
# déjà toute seule, avant la nôtre).
func _ready() -> void:
	_ethtr_creer_bouton()


func _ethtr_creer_bouton() -> void:
	if _cancel_button == null:
		return
	# Copie SANS les signaux (sinon notre bouton annulerait aussi) : on garde
	# les groupes, le script et l'instanciation
	var b = _cancel_button.duplicate(DUPLICATE_GROUPS | DUPLICATE_SCRIPTS | DUPLICATE_USE_INSTANCING)
	# Le nom unique « %CancelButton » ne doit pas être copié
	if "unique_name_in_owner" in b:
		b.unique_name_in_owner = false
	b.name = "EthtrSwapButton"
	b.text = tr("ETHTR_SWAP")
	b.hide()
	var parent = _cancel_button.get_parent()
	parent.add_child(b)
	# Juste au-dessus d'« Annuler »
	parent.move_child(b, _cancel_button.get_index())
	var _e = b.connect("pressed", self, "_ethtr_on_echange_pressed")
	_ethtr_bouton_echange = b


# Fonction ORDINAIRE : le jeu (et les mods chargés après) règlent leurs
# boutons, puis on règle le nôtre.
func _update_button_visibilities() -> void:
	._update_button_visibilities()
	ethtr_maj_bouton_echange()


func ethtr_maj_bouton_echange() -> void:
	if _ethtr_bouton_echange == null:
		return
	var montrer = _item_data is WeaponData and _cancel_button.visible and _pending_upgrade == null
	if montrer:
		montrer = _ethtr_boutique() != null and RunData.get_player_weapons_ref(player_index).size() >= 2
	if montrer:
		montrer = ETHTR_ECHANGE.autorise(player_index)
	_ethtr_bouton_echange.visible = montrer
	_ethtr_bouton_echange.focus_mode = FOCUS_ALL if (montrer and _focused) else FOCUS_NONE
	_update_button_focus_neighbours()


# Même chose que le jeu, avec notre bouton dans la liste (navigation manette)
func _update_button_focus_neighbours() -> void:
	var visible_buttons: = []
	for button in [_combine_button, _upgrade_button, _discard_button, _ethtr_bouton_echange, _cancel_button]:
		if button != null and button.visible:
			visible_buttons.push_back(button)
	visible_buttons.sort_custom(self, "_is_above_in_container")
	for i in visible_buttons.size():
		var button: Control = visible_buttons[i]
		var above: Control = visible_buttons[i - 1] if i > 0 else button
		var below: Control = visible_buttons[i + 1] if i < visible_buttons.size() - 1 else button
		button.focus_neighbour_top = button.get_path_to(above)
		button.focus_neighbour_bottom = button.get_path_to(below)


# Pendant le choix d'une amélioration méca (DLC), le jeu cache ses boutons :
# on cache le nôtre aussi
func _on_UpgradeButton_pressed() -> void:
	._on_UpgradeButton_pressed()
	if _pending_upgrade != null and _ethtr_bouton_echange != null:
		_ethtr_bouton_echange.hide()


func _ethtr_on_echange_pressed() -> void:
	if not _item_data is WeaponData:
		return
	_ethtr_source = _item_data
	_ethtr_teinter(_ethtr_source, true)
	# Comme « Annuler » : la bulle se ferme, le focus revient sur l'arme
	_on_CancelButton_pressed()


# Appelée quand on CLIQUE sur une arme (la bulle prend le focus)
func focus() -> void:
	.focus()
	if _ethtr_source == null:
		return
	if _item_data == _ethtr_source:
		# Même arme : on annule l'échange, sa bulle reste ouverte normalement
		_ethtr_teinter(_ethtr_source, false)
		_ethtr_source = null
		return
	if _item_data is WeaponData:
		# Après que le jeu a fini d'ouvrir la bulle (même image = trop tôt)
		call_deferred("_ethtr_finir_echange", _item_data)


func _ethtr_finir_echange(cible) -> void:
	var source = _ethtr_source
	_ethtr_source = null
	var boutique = _ethtr_boutique()
	if source == null or cible == null or boutique == null:
		return
	if ETHTR_ECHANGE.echanger(player_index, source, cible):
		# La rangée d'armes est redessinée dans le nouvel ordre
		boutique._get_gear_container(player_index).set_weapons_data(RunData.get_player_weapons(player_index))
	else:
		_ethtr_teinter(source, false)
	# Comme « Annuler » : la bulle se ferme, le focus revient sur la 2e arme
	_on_CancelButton_pressed()


# La boutique (solo ou coop) si on y est, sinon null (ex. écran de fin de
# vague) : c'est elle qui sait redessiner la rangée d'armes
func _ethtr_boutique():
	if not is_inside_tree():
		return null
	var scene = get_tree().current_scene
	if scene != null and scene.has_method("_get_gear_container"):
		return scene
	return null


func _ethtr_teinter(arme, actif: bool) -> void:
	var boutique = _ethtr_boutique()
	if boutique == null or arme == null:
		return
	var elements = boutique._get_gear_container(player_index).weapons_container._elements
	for element in elements.get_children():
		if element.item == arme and not element.is_queued_for_deletion():
			element.modulate = ETHTR_TEINTE_SOURCE if actif else Color(1, 1, 1, 1)
