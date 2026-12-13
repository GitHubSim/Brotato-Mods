extends "res://ui/menus/ingame/upgrades_ui_player_container.gd"

# =============================================================================
#  CAISSES (fin de vague) : bouton « Installer » pour 8R0-DR1LL.
#
#  L'objet d'une caisse est gratuit. Pour l'installer (le prendre ET réparer
#  sa pièce), on ne paie que le SURCOÛT de l'installation en boutique (le
#  même % qu'en boutique, selon le stade). Le bouton est une copie de
#  « Recycler » (pour avoir le même affichage : texte, puis « -3 » et
#  l'icône des matériaux), placée sous « Prendre », copiée SANS ses
#  connexions (sinon un clic recyclerait l'objet !).
#
#  Au clic : on paie, on compte l'objet pour sa pièce (ETHMC_PIECES.noter),
#  puis on fait exactement comme « Prendre » : le jeu donne l'objet.
# =============================================================================

const ETHMC_PIECES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")

var _ethmc_bouton: Button = null
# Voisins de focus d'origine de « Prendre » (en bas) et « Recycler » (en
# haut), pour les remettre quand notre bouton est caché
var _ethmc_voisins_origine = null


func show_item(item_data: ItemParentData) -> void:
	.show_item(item_data)
	_ethmc_maj_bouton()


func _ethmc_maj_bouton() -> void:
	var montrer = _item_data is ItemData and ETHMC_PIECES.peut_installer(_item_data, player_index)
	if not montrer:
		if _ethmc_bouton != null:
			_ethmc_bouton.hide()
			_ethmc_relier(false)
		return
	if _ethmc_bouton == null:
		# 2 = groupes, 4 = scripts, 8 = instanciation : tout SAUF les signaux
		_ethmc_bouton = _discard_button.duplicate(2 | 4 | 8)
		_ethmc_bouton.name = "EthmcInstallButton"
		_take_button.get_parent().add_child_below_node(_take_button, _ethmc_bouton)
		_ethmc_bouton.connect("pressed", self, "_ethmc_on_installer")
		# Pas d'icône de raccourci (la touche F reste pour « Recycler »)
		var raccourci = _ethmc_bouton.get_node_or_null("button_y_icon")
		if raccourci != null:
			raccourci.hide()
	var piece = ETHMC_PIECES.piece_de(_item_data, player_index)
	var prix = ETHMC_PIECES.surcout_caisse(_item_data, player_index)
	_ethmc_bouton.icon = null
	_ethmc_bouton.disabled = RunData.get_player_currency(player_index) < prix
	_ethmc_bouton.show()
	_ethmc_relier(true)
	# L'affichage de « Recycler » (RecycleValueDisplay, copié avec le
	# bouton) est une rangée (HBoxContainer) : texte, matériaux, icône des
	# matériaux, pièces mécas, icône des pièces mécas. On veut :
	#     Installer [icône de la pièce] +4      -10 [icône des matériaux]
	# Sa fonction update_button écrit « +10 » (on GAGNE en recyclant) : on
	# met « -10 ». La partie « pièces mécas » ne sert pas ici : on la
	# réutilise pour l'icône de la pièce et le « +4 » (points de
	# réparation). Avantage : le jeu change déjà la couleur de ce texte
	# (survol, sélection, grisé) avec le reste du bouton.
	var points = "+" + str(ETHMC_PIECES.points_objet(_item_data))
	var affichage = _ethmc_bouton.get_node_or_null("RecycleValueDisplay")
	if affichage == null:
		_ethmc_bouton.text = tr("ETHMC_INSTALLER_COURT") + " (" + tr(ETHMC_PIECES.NOMS[piece]) + " " + points + ") -" + str(prix)
		return
	affichage.update_button(tr("ETHMC_INSTALLER_COURT"), prix, 0)
	affichage.get_node("MaterialsLabel").text = "-" + str(prix)
	var icone_piece: TextureRect = affichage.get_node("MecaPartsIcon")
	var texte_points: Label = affichage.get_node("MecaPartsLabel")
	icone_piece.texture = ETHMC_PIECES.icone(piece)
	icone_piece.show()
	texte_points.text = points
	texte_points.show()
	# On range : texte, icône de la pièce, « +4 », puis le reste
	affichage.move_child(icone_piece, 1)
	affichage.move_child(texte_points, 2)


# MANETTE : on enchaîne les voisins de focus à la main, Prendre ->
# Installer -> Recycler (et retour). Pourquoi : notre bouton est une COPIE
# de « Recycler », il a donc copié ses voisins (ceux de Recycler !) ; et en
# coop, l'émulateur de focus suit d'abord ces voisins écrits (focus
# neighbours) avant de chercher le bouton le plus proche. Sans ça, la
# manette pouvait sauter par-dessus « Installer ».
func _ethmc_relier(montre: bool) -> void:
	if _ethmc_voisins_origine == null:
		_ethmc_voisins_origine = [_take_button.focus_neighbour_bottom, _discard_button.focus_neighbour_top]
	if montre:
		_take_button.focus_neighbour_bottom = _take_button.get_path_to(_ethmc_bouton)
		_ethmc_bouton.focus_neighbour_top = _ethmc_bouton.get_path_to(_take_button)
		_ethmc_bouton.focus_neighbour_bottom = _ethmc_bouton.get_path_to(_discard_button)
		_discard_button.focus_neighbour_top = _discard_button.get_path_to(_ethmc_bouton)
		# À gauche : comme « Prendre » (même parent : le chemin marche pareil)
		_ethmc_bouton.focus_neighbour_left = _take_button.focus_neighbour_left
	else:
		_take_button.focus_neighbour_bottom = _ethmc_voisins_origine[0]
		_discard_button.focus_neighbour_top = _ethmc_voisins_origine[1]


func _ethmc_on_installer() -> void:
	if _button_pressed or _item_data == null or _ethmc_bouton.disabled:
		return
	var prix = ETHMC_PIECES.surcout_caisse(_item_data, player_index)
	if RunData.get_player_currency(player_index) < prix:
		return
	RunData.remove_currency(prix, player_index)
	ETHMC_PIECES.noter(_item_data, player_index)
	# Puis exactement comme « Prendre » (le jeu donne l'objet)
	_on_TakeButton_pressed()
