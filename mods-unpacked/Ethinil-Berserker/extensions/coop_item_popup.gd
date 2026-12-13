extends "res://ui/menus/shop/coop_item_popup.gd"

# =============================================================================
#  Boutique COOP : la fiche de la hache du Berserker.
#
#  D'habitude, une arme survolée affiche « Appuyez sur A pour voir les
#  actions possibles » ; A ouvre alors les boutons (Combiner, Recycler,
#  Annuler…). Pour la hache :
#   - pas de phrase (il n'y a pas d'actions à voir) ;
#   - A ouvre DIRECTEMENT la fenêtre d'évolution, comme le bouton
#     « Évolution » posé à droite de la hache (extensions/coop_shop.gd) ;
#   - au dernier stade, A ouvre les boutons normaux, mais seulement
#     « Mécaniser » et « Annuler » (si la hache est mécanisable, voir
#     ETHBK_EVOLUTION.mecanisable) ; sinon A ne fait rien (comme un objet).
#  La fenêtre est ouverte par la boutique coop, à qui on envoie le signal
#  normal du jeu « item_combine_button_pressed » : pour la hache, elle
#  ouvre la fenêtre au lieu de combiner.
#
#  Pourquoi une extension du panneau COOP : il HÉRITE du panneau solo
#  (ItemPopup) ; une extension posée sur un script parent qui a un
#  class_name n'atteint pas toujours ses scripts enfants. En solo, la hache
#  n'a aucun bouton (extensions/item_popup.gd), le bouton est à côté.
# =============================================================================

const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")

var ethbk_hache_demandee = null


# A sur la hache : le gestionnaire de popups ne « focus » la fiche que si
# elle a des boutons à montrer. On répond oui pour la hache (sauf au dernier
# stade), avec la règle du jeu (item_popup.gd), sans appeler le parent : si
# l'extension SOLO (« pas de boutons sur la hache ») atteint ce panneau par
# héritage, elle ne doit pas nous bloquer.
func should_show_buttons(item_data: ItemParentData, focused: bool) -> bool:
	if ETHBK_EVOLUTION.est_hache(item_data):
		if ETHBK_EVOLUTION.etat(player_index).dernier and not ETHBK_EVOLUTION.mecanisable(item_data, player_index):
			return false
		return buttons_enabled and (not RunData.is_coop_run or focused)
	return .should_show_buttons(item_data, focused)


# Le gestionnaire appelle focus() quand le joueur appuie sur A. Pour la
# hache : pas de boutons, on demande la fenêtre d'évolution. DIFFÉRÉ : juste
# après nous, le gestionnaire prévient la boutique (« element_pressed ») ;
# en passant après lui, c'est bien la fenêtre qui reste ouverte.
func focus() -> void:
	if ETHBK_EVOLUTION.est_hache(_item_data) and not ETHBK_EVOLUTION.etat(player_index).dernier:
		ethbk_hache_demandee = _item_data
		call_deferred("ethbk_demander_evolution")
		return
	.focus()


func ethbk_demander_evolution() -> void:
	if ethbk_hache_demandee != null:
		emit_signal("item_combine_button_pressed", ethbk_hache_demandee)
		ethbk_hache_demandee = null


# Pas de phrase « Appuyez sur A pour voir les actions possibles » sur la hache
# (sauf au dernier stade si on peut la mécaniser : là, il y a une action)
func show_inventory_hint(item_data: ItemParentData) -> void:
	if ETHBK_EVOLUTION.est_hache(item_data) and not ETHBK_EVOLUTION.mecanisable(item_data, player_index):
		_coop_inventory_hint.hide()
		return
	.show_inventory_hint(item_data)


# Au dernier stade : boutons du jeu, sans Combiner ni Recycler (même code que
# l'extension solo, répété ici au cas où elle n'atteint pas ce panneau)
func _update_button_visibilities() -> void:
	._update_button_visibilities()
	if ETHBK_EVOLUTION.est_hache(_item_data):
		_combine_button.hide()
		_discard_button.hide()
		_update_button_focus_neighbours()
