extends "res://ui/menus/shop/item_popup.gd"

# =============================================================================
#  Boutique : la hache du Berserker n'a AUCUN bouton d'action.
#
#  Le panneau qui s'ouvre quand on clique sur une arme (item_popup) propose
#  d'habitude Combiner, Recycler (ou Brûler), Mécaniser (DLC) et Annuler.
#  La Faucheuse d'âmes est liée au Berserker par un pacte : on ne la
#  recycle pas, on ne la combine pas. Elle n'évolue que par notre bouton
#  « Évolution ».
#
#  EXCEPTION (27/11) : au dernier stade, la hache-démon apaisée n'est plus
#  maudite, on peut la MÉCANISER (DLC Primal Dread). Le panneau s'ouvre alors
#  avec seulement « Mécaniser » et « Annuler » : on cache Combiner et
#  Recycler juste après que le jeu a réglé ses boutons
#  (_update_button_visibilities).
#
#  Le jeu décide de tout dans une seule fonction : should_show_buttons().
#  Pour un objet (pas une arme), elle répond déjà « non » : clic = simple
#  fiche, sans boutons ni focus. On répond « non » aussi pour la hache, et
#  elle se comporte comme un objet. Le gestionnaire de popups
#  (popup_manager.gd) passe par la même fonction
#  (will_show_buttons_when_focused) avant de donner le focus : rien d'autre
#  à faire.
# =============================================================================

# Nom UNIQUE : l'extension coop (coop_item_popup.gd) hérite de ce panneau et
# déclare déjà « ETHBK_EVOLUTION ». Godot 3 refuse qu'un enfant redéclare
# une constante de son parent (« already exists in a parent class »).
const ETHBK_EVO_PANNEAU = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")


func should_show_buttons(item_data: ItemParentData, focused: bool) -> bool:
	if ETHBK_EVO_PANNEAU.est_hache(item_data):
		if not ETHBK_EVO_PANNEAU.mecanisable(item_data, player_index):
			return false
	return .should_show_buttons(item_data, focused)


# Fonction ORDINAIRE : le jeu règle ses boutons, puis on retire ceux qui
# n'ont pas de sens pour la hache. Le jeu fait pareil avec l'effet
# « armes verrouillées » (lock_current_weapons).
func _update_button_visibilities() -> void:
	._update_button_visibilities()
	ethbk_cacher_boutons()


func ethbk_cacher_boutons() -> void:
	if not ETHBK_EVO_PANNEAU.est_hache(_item_data):
		return
	_combine_button.hide()
	_discard_button.hide()
	# Les voisins de focus (manette) ne doivent pointer que vers les boutons
	# encore visibles
	_update_button_focus_neighbours()
