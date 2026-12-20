extends "res://ui/menus/run/character_selection.gd"

# =============================================================================
#  Module QOL (préfixe ethqol_) sur l'écran de choix du perso :
#   1. B / Échap = Retour, aussi en coop ;
#   2. « Bas » sur la dernière ligne de la grille ne renvoie plus en haut.
#
#  --- 1. B = Retour ---
#  Comment marche le jeu (base_selection.gd, classe parente de cet écran) :
#   - appuyer sur B retire d'abord le « prêt » du joueur qui a déjà choisi ;
#   - relâcher B revient en arrière SEULEMENT si _can_go_back_with_ui_cancel()
#     dit oui. Le jeu ne dit oui qu'en solo : en coop, B ne fait rien.
#  On dit oui tout le temps. En coop, un joueur prêt qui appuie sur B
#  retire donc d'abord son « prêt » (le jeu ignore alors le relâchement) ;
#  un 2e B revient au menu.
#
#  Le bouton Retour du jeu fait 2 choses de plus que B : il remet la zone
#  « au hasard » si c'était le réglage, et il sauvegarde. On les ajoute
#  quand le retour vient de B, pour que B et le bouton fassent pareil.
# =============================================================================

# =============================================================================
#  2. Plus de « bas » qui fait le tour.
#  La grille (ui/menus/shop/inventory.gd, __set_focus_neighbours) donne aux
#  cases de la DERNIÈRE ligne un voisin du bas = la case de la 1re ligne,
#  parce que la grille du jeu a « set_neighbour_bottom » coché (scène
#  character_selection.tscn, Inventory1). On le décoche : sans voisin imposé,
#  la manette cherche la case la plus proche en dessous… et il n'y en a pas,
#  donc on reste sur la dernière ligne. Le haut ne change pas (la 1re ligne
#  monte déjà vers le panneau d'options, voisin hérité de la grille).
#  Cette grille est aussi celle des autres joueurs en coop : on le fait pour
#  toutes. Le réglage reste sur le nœud, même quand la grille est refaite.
# =============================================================================

func _ready() -> void:
	for inventaire in _get_inventories():
		inventaire.set_neighbour_bottom = false
		inventaire.queue_set_focus_neighbours()


# Vrai quand le retour vient du bouton Retour (qui fait déjà tout lui-même)
var _ethqol_par_bouton: = false


func _can_go_back_with_ui_cancel() -> bool:
	return true


func _on_BackButton_pressed():
	_ethqol_par_bouton = true
	._on_BackButton_pressed()


func _go_back() -> void:
	if not _ethqol_par_bouton:
		# Mêmes étapes que _on_BackButton_pressed() du jeu
		if RunData.is_streamplay_run:
			Streamplay.stop()
		if ProgressData.settings.zone_is_random:
			_zone_selection_button.selected = _random_zone_index
			_on_ZoneSelectionButton_item_selected(_random_zone_index)
		ProgressData.save()
	._go_back()
