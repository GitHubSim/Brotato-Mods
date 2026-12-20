extends "res://ui/menus/run/item_set_bar.gd"

# =============================================================================
#  Module Roster : ajoute le bouton « Brotato Vanilla » EN PREMIER dans la
#  barre des extensions de l'écran du perso (touche X), suivi d'un trait.
#  Il marche comme les autres : icône teintée par sa couleur (crème), logo au
#  survol, clic = coché / décoché (ProgressData.set_item_set_selected).
#
#  Le _ready() du jeu a déjà créé les boutons des vraies extensions : en
#  Godot 3, le moteur appelle _ready() de CHAQUE niveau d'héritage (le parent
#  d'abord), donc pas besoin d'appeler ._ready().
# =============================================================================

const ETHRO = preload("res://mods-unpacked/Ethinil-BrotatoTweakSuite/roster/ethro_roster.gd")


func _ready() -> void:
	ethro_ajouter_vanilla()


func ethro_ajouter_vanilla() -> void:
	var vanilla = ETHRO.VANILLA
	if _updates.has(vanilla):
		return
	var autres_boutons = not _buttons.empty()

	# _add_button() du jeu le crée et le range À LA FIN : on le remonte
	_add_button(vanilla)
	var bouton = _buttons.pop_back()
	var _u = _updates.pop_back()
	_buttons.push_front(bouton)
	_updates.push_front(vanilla)
	_buttons_container.move_child(bouton, 0)

	# Un trait entre Vanilla et les extensions (comme entre DLC et mises à jour)
	if autres_boutons:
		_add_separator()
		_buttons_container.move_child(_separators.back(), 1)

	visible = true
	_apply_layout()
