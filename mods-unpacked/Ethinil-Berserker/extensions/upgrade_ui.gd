extends "res://ui/menus/upgrades/upgrade_ui.gd"

# =============================================================================
#  Écran des améliorations, MONTÉE DE NIVEAU : chaque carte (UpgradeUI) montre
#  une amélioration de stat. Si elle intéresse le Berserker (Vol de vie,
#  Critique), on pose nos petites icônes en haut à droite de la carte
#  (content/ui/ethbk_icones.gd).
#
#  Pourquoi pas sur le bouton « Choisir » ? En coop, ce bouton est invisible
#  et couvre toute la carte : une icône dessus flotterait au milieu.
#
#  Comment on place les icônes : la carte est un PanelContainer, qui étire
#  ses enfants pour remplir le panneau, SAUF si on lui dit le contraire avec
#  les « Size Flags » (comme dans l'Inspecteur, section Size Flags) :
#  ShrinkEnd en horizontal = collé à droite ; aucune case en vertical (0) =
#  collé en haut. Comparaison Unity : des ancres en haut à droite.
#
#  La même carte resert à chaque relance : on retire nos anciennes icônes à
#  chaque set_upgrade.
# =============================================================================

const ETHBK_ICONES_NIVEAU = preload("res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_icones.gd")
const ETHBK_TAILLE_ICONE = 40

var ethbk_boite_icones: HBoxContainer = null


func set_upgrade(p_upgrade_data: UpgradeData, player_index: int) -> void:
	.set_upgrade(p_upgrade_data, player_index)
	if ethbk_boite_icones != null and is_instance_valid(ethbk_boite_icones):
		remove_child(ethbk_boite_icones)
		ethbk_boite_icones.queue_free()
	ethbk_boite_icones = null

	var icones = ETHBK_ICONES_NIVEAU.pour(p_upgrade_data, player_index)
	if icones.empty():
		return
	var boite = HBoxContainer.new()
	boite.size_flags_horizontal = Control.SIZE_SHRINK_END
	# « ShrinkBegin » n'existe pas en Godot 3 : c'est la valeur 0 (aucune
	# case cochée dans Size Flags) = taille minimale, collé au début (en haut)
	boite.size_flags_vertical = 0
	boite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for icone in icones:
		var r = TextureRect.new()
		r.texture = icone
		r.expand = true
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.rect_min_size = Vector2(ETHBK_TAILLE_ICONE, ETHBK_TAILLE_ICONE)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boite.add_child(r)
	add_child(boite)
	ethbk_boite_icones = boite
