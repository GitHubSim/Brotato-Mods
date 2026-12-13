extends Reference

# =============================================================================
#  Pose / retire le fond doré animé (ethbk_fond_dore.tres) sous une case ou
#  une icône. C'est un ColorRect avec le shader, placé EN PREMIER parmi les
#  enfants : il se dessine au-dessus du fond du jeu mais sous le cadre de
#  malédiction et l'icône.
#  Utilisé par extensions/inventory_element.gd et extensions/item_description.gd
# =============================================================================

const MATERIAU = "res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_fond_dore.tres"
const NOM = "EthbkFondDore"


static func poser(parent: Control) -> void:
	if parent.has_node(NOM):
		return
	var fond = ColorRect.new()
	fond.name = NOM
	fond.material = load(MATERIAU)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fond.anchor_right = 1.0
	fond.anchor_bottom = 1.0
	parent.add_child(fond)
	parent.move_child(fond, 0)


static func retirer(parent: Control) -> void:
	if parent.has_node(NOM):
		var fond = parent.get_node(NOM)
		parent.remove_child(fond)
		fond.queue_free()
