extends "res://ui/menus/shop/coop_item_popup.gd"

# =============================================================================
#  Fenêtre de l'objet survolé en BOUTIQUE COOP : rappel des raccourcis.
#
#  En coop, les cartes de la boutique n'ont pas de boutons : le jeu affiche
#  sous la fenêtre de l'objet survolé des rappels « Appuyez sur [touche]
#  pour … » (verrouiller, bannir, démonter…). Pour 8R0-DR1LL :
#   - objet INSTALLABLE : le rappel « Démonter » devient « Appuyez sur
#     [touche] pour installer l'objet : prix » (même touche, voir
#     extensions/coop_shop.gd) ; le rappel « Bannir » est caché, car cette
#     touche installe au lieu de bannir ;
#   - objet DÉMONTABLE (pièce déjà réparée) : le rappel « Démonter » normal
#     du jeu, avec son prix.
#
#  On laisse d'abord le jeu tout régler (.show_shop_hints), puis on corrige.
#  Les rappels sont des nœuds du jeu (CoopShopHint) : on remplit leurs deux
#  textes (_label1 avant la touche, _label2 après) comme il le fait.
# =============================================================================


func show_shop_hints(p_shop_item: ShopItem) -> void:
	.show_shop_hints(p_shop_item)
	if p_shop_item == null or not is_instance_valid(p_shop_item):
		return
	if p_shop_item.has_method("ethmc_installable") and p_shop_item.ethmc_installable():
		_coop_dismantle_hint.visible = true
		_coop_ban_hint.visible = false
		# Même découpage que le jeu : « Appuyez sur » | touche | « pour … : 25 »
		var texte = Text.text("ETHMC_COOP_INSTALLER_HINT", ["{0}", str(p_shop_item.ethmc_prix())])
		var morceaux = texte.split("{0}")
		_coop_dismantle_hint._label1.text = morceaux[0].strip_edges()
		_coop_dismantle_hint._label2.text = morceaux[1].strip_edges() if morceaux.size() > 1 else ""
	elif p_shop_item.has_method("_ethmc_peut_demonter") and p_shop_item._ethmc_peut_demonter():
		_coop_dismantle_hint.visible = true
		_coop_ban_hint.visible = false
		# Le texte normal du jeu (« … pour démonter l'objet (prix) »)
		_coop_dismantle_hint.update_text(p_shop_item)
