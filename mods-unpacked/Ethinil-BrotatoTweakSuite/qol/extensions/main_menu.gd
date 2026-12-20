extends "res://ui/menus/pages/main_menu.gd"

# =============================================================================
#  Module QOL (préfixe ethqol_) : sur l'écran d'accueil, B / Échap met le
#  curseur sur « Quitter » (sans quitter : il faut encore A pour confirmer),
#  au lieu de devoir descendre ou monter jusqu'à lui.
#  Dans le jeu de base, B ne fait rien sur cet écran.
#
#  Précautions :
#   - seulement quand l'écran d'accueil est affiché (pas Options, Codex,
#     Profil…) et que le bouton Quitter existe (il est caché sur consoles) ;
#   - pas quand une fenêtre est ouverte par-dessus (pile « modale » du
#     viewport, ex. une liste déroulante) ;
#   - pas pendant l'image où l'on vient de REVENIR sur l'accueil : le B qui
#     ferme Options (et nous ramène ici) ne doit pas aussi sauter sur
#     Quitter. On retient donc le numéro d'image où l'écran est réapparu.
#
#  En Godot 3, _ready() et _input() sont appelés à chaque niveau d'héritage :
#  pas besoin d'appeler la version du jeu (qui n'a d'ailleurs pas d'_input).
# =============================================================================

# Numéro d'image (Engine.get_idle_frames) où l'accueil est réapparu
var _ethqol_reapparu: = -1


func _ready() -> void:
	var _e = connect("visibility_changed", self, "_ethqol_on_visibility_changed")


func _ethqol_on_visibility_changed() -> void:
	if visible:
		_ethqol_reapparu = Engine.get_idle_frames()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if not is_visible_in_tree() or Engine.get_idle_frames() <= _ethqol_reapparu:
		return
	if quit_button == null or not quit_button.is_visible_in_tree() or quit_button.focus_mode == FOCUS_NONE:
		return
	if get_viewport().gui_has_modal_stack():
		return
	if quit_button.has_focus():
		return
	quit_button.grab_focus()
	get_tree().set_input_as_handled()
