extends "res://ui/menus/shop/shop_item.gd"

# =============================================================================
#  Carte d'objet de la BOUTIQUE : « Installer » et « Démonter » pour 8R0-DR1LL.
#
#  On RÉUTILISE le bouton « Démonter » du jeu (Primal Dread), celui qui
#  s'affiche sous une arme mécanisée, dans la case de « Bannir ». Pour nos
#  objets, il prend la place de « Bannir » (caché ET désactivé) :
#    - pièce pas encore réparée :  [R] Installer 25 [mat.] +2 [pièce]
#    - pièce déjà réparée (20 %) :  [R] Démonter 12 [mat.] +1 [pièce méca]
#  Pourquoi pas un 3e bouton : en solo, la ligne du bas n'a la place que
#  pour 2 boutons. Et un objet qu'on peut installer, on ne le bannit pas.
#
#  COOP : cartes compactes, le jeu cache ces boutons. Même raccourci, rappelé
#  par la fenêtre de l'objet survolé (extensions/coop_item_popup.gd).
# =============================================================================

const ETHMC_PIECES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")


# Le jeu appelle d'abord manage_ban_button_visibility, puis celle-ci
# (voir activate() dans shop_item.gd) : on passe donc APRÈS « Bannir »
func manage_dismantle_button_visibility() -> void:
	.manage_dismantle_button_visibility()
	if ethmc_installable():
		_ethmc_preparer_bouton(
			ethmc_prix(),
			tr("ETHMC_INSTALLER_RACCOURCI"),
			ETHMC_PIECES.points_objet(item_data),
			ETHMC_PIECES.icone(ETHMC_PIECES.piece_de(item_data, player_index)))
	elif _ethmc_peut_demonter():
		_ethmc_preparer_bouton(
			get_dismantle_price(),
			tr("ETHMC_DEMONTER_RACCOURCI"),
			1,
			MECA_PART_ICON)   # l'icône de pièce méca du jeu


# Remplit le bouton « Démonter » du jeu (un ButtonWithIcon) comme le fait
# manage_dismantle_button_visibility du jeu, mais avec NOS valeurs
func _ethmc_preparer_bouton(prix: int, texte: String, points: int, icone: Texture) -> void:
	# « Bannir » laisse sa place : caché ET désactivé (sinon le raccourci
	# pourrait encore bannir, et la manette pourrait encore le viser)
	_ban_button.disable()
	_ban_button.hide()

	_dismantle_button.reinitialize_colors(player_index)
	# set_value : le prix passe en rouge si on n'a pas assez (le jeu le
	# remet à jour tout seul dans update_color, tant que le bouton est visible)
	_dismantle_button.set_value(prix, RunData.get_player_currency(player_index))
	_dismantle_button.set_text(texte + " " + str(prix))
	if _dismantle_parts_label != null:
		var vert: = Color(ProgressData.settings.color_positive)
		_dismantle_parts_label.text = "+" + str(points)
		_dismantle_parts_label.add_color_override("font_color", vert)
		_dismantle_parts_label.set_meta(ButtonWithIcon.META_FOCUS_FONT_COLOR_KEY, vert.darkened(0.5))
		_dismantle_parts_label.visible = true
	_dismantle_button.set_additional_icon(icone)
	if not RunData.is_coop_run:
		_dismantle_button.show()
	_dismantle_button.activate()


# « Démonter » (Primal Dread) : d'habitude seulement pour une arme
# mécanisée. On l'autorise pour les objets de la liste dont la PIÈCE EST
# DÉJÀ RÉPARÉE, tirés « avec une pièce méca » (20 %, comme les armes du jeu).
# Le reste (payer, donner la pièce méca, retirer l'objet) est fait par la
# boutique du jeu, qui marche pour n'importe quel objet.
func _ethmc_peut_demonter() -> bool:
	if item_data == null or not (item_data is ItemData):
		return false
	if not ETHMC_PIECES.a_le_mecha(player_index):
		return false
	return (ETHMC_PIECES.plus_utile(item_data, player_index)
		and ETHMC_PIECES.est_demontable(item_data))


func ethmc_prix() -> int:
	return ETHMC_PIECES.prix_installation(value, player_index)


# Peut-on installer CET objet maintenant ? (bouton, raccourci R / B)
func ethmc_installable() -> bool:
	return (item_data != null
		and ETHMC_PIECES.peut_installer(item_data, player_index))


# Le bouton (clic, ou raccourci relâché) : on installe au lieu de démonter
func _on_DismantleButton_pressed():
	if ethmc_installable():
		_ethmc_on_installer()
		return
	._on_DismantleButton_pressed()


func _ethmc_on_installer() -> void:
	if not active or not ethmc_installable():
		return
	var prix = ethmc_prix()
	if RunData.get_player_currency(player_index) < prix:
		# Même réaction que le jeu quand on n'a pas assez
		var conteneur = get_parent()
		while conteneur != null and not conteneur.has_signal("shop_item_insufficient_currency"):
			conteneur = conteneur.get_parent()
		if conteneur != null:
			conteneur.emit_signal("shop_item_insufficient_currency", self)
		return

	var boutique = get_tree().current_scene
	ETHMC_PIECES.installer(item_data, player_index)
	RunData.remove_currency(prix, player_index)
	RunData.unlock_player_shop_item(item_data, player_index)

	# Comme « Démonter » dans base_shop.gd : on retire l'objet de la liste de
	# la boutique, puis on rafraîchit l'affichage
	if boutique != null and "_shop_items" in boutique:
		for ligne in boutique._shop_items[player_index]:
			if ligne[0].my_id_hash == item_data.my_id_hash:
				boutique._shop_items[player_index].erase(ligne)
				break
	deactivate()
	if boutique != null and boutique.has_method("_update_stats"):
		boutique._update_stats(player_index)
		boutique._get_shop_items_container(player_index).reload_shop_items()
		boutique._refresh_bonus_free_reroll(player_index)
		# L'objet installé arrive dans l'inventaire, un nouveau stade change l'arme :
		# on rafraîchit l'inventaire affiché (objets et armes)
		var equipement = boutique._get_gear_container(player_index)
		equipement.set_items_data(RunData.get_player_items(player_index))
		equipement.set_weapons_data(RunData.get_player_weapons(player_index))
		if "dismantle_weapons_sounds" in boutique and boutique.dismantle_weapons_sounds.size() > 0:
			SoundManager.play(Utils.get_rand_element(boutique.dismantle_weapons_sounds), 0, 0.1, true)
