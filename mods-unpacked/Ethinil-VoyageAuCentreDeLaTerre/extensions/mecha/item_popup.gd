extends "res://ui/menus/shop/item_popup.gd"

# =============================================================================
#  Fenêtre qui s'ouvre quand on clique sur une arme de l'inventaire
#  (boutique et fin de vague) : boutons Combiner / Améliorer méca /
#  Recycler / Annuler.
#
#  Pour les armes du mecha (Sparky et la MK-Gun), on cache « Recycler »
#  et « Combiner » : elles font partie du mecha, on ne peut pas les vendre.
#  (« Améliorer méca », lui, est réglé dans extensions/item_service.gd :
#  caché avant le MK4, autorisé au MK4.)
#
#  On laisse d'abord le jeu décider de tout (._update_button_visibilities),
#  puis on cache nos deux boutons par-dessus.
# =============================================================================

const ETHMC_STADES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")


func _update_button_visibilities() -> void:
	._update_button_visibilities()
	# Sparky et la MK-Gun font partie du mecha (quête 8R0-DR1LL). Le
	# Contrôleur de drone du Pilote, lui, est une arme normale.
	if _item_data is WeaponData and ETHMC_STADES.IDS_ARMES_MECHA.has(_item_data.weapon_id):
		_combine_button.hide()
		_discard_button.hide()
		# On recalcule la navigation manette/clavier entre les boutons
		# restants, sinon la flèche bas viserait un bouton caché
		_update_button_focus_neighbours()
