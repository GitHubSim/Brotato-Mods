extends "res://ui/menus/shop/shop_item.gd"

# =============================================================================
#  Carte d'objet de la BOUTIQUE : bouton « Installer (pièce) » pour 8R0-DR1LL.
#
#  Pour un objet de la liste des pièces (ethmc_pieces.gd) dont la pièce n'est
#  pas encore réparée : raccourci « Installer » (R / B), rappelé dans la
#  carte. Un peu plus cher que l'achat (surcoût) : l'objet va dans
#  l'inventaire ET répare sa pièce. Pièce réparée : « Démonter » (parfois).
#
#  COOP : les cartes sont compactes, le jeu n'y montre pas les boutons
#  (Bannir, Démonter…). On garde le même RACCOURCI, sans notre petite ligne
#  dans la carte : c'est la fenêtre de l'objet survolé qui le rappelle
#  (extensions/coop_item_popup.gd), comme le jeu pour « Démonter ».
# =============================================================================

const ETHMC_PIECES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")



func manage_dismantle_button_visibility() -> void:
	.manage_dismantle_button_visibility()
	if ethmc_installable():
		_ethmc_mode_demonter = false
		if RunData.is_coop_run:
			# Coop : pas de ligne dans la carte, le raccourci suffit (rappelé
			# par la fenêtre de l'objet)
			_ethmc_cacher_astuce()
		else:
			_ethmc_montrer_astuce()
	else:
		_ethmc_cacher_astuce()
		if _ethmc_peut_demonter():
			_ethmc_montrer_demonter()
		else:
			_ethmc_mode_demonter = false


# « Démonter » (Primal Dread) : d'habitude seulement pour une arme
# mécanisée. 8R0-DR1LL n'a pas d'armes en boutique, donc aucun moyen d'avoir
# des pièces mécas en boutique. On l'autorise donc pour les objets de la
# liste dont la PIÈCE EST DÉJÀ RÉPARÉE (on n'en a plus besoin pour le
# mecha) : on paie le prix de démontage, on gagne 1 pièce méca. Le reste
# (payer, donner la pièce méca, retirer l'objet) est fait par la boutique
# du jeu, qui marche pour n'importe quel objet.
func _ethmc_peut_demonter() -> bool:
	if item_data == null or not (item_data is ItemData):
		return false
	if not ETHMC_PIECES.est_le_perso(player_index):
		return false
	# Seulement les objets tirés « avec une pièce méca » (20 %, comme les
	# armes mécanisées du jeu), sinon c'est la fête à la pièce méca
	return (ETHMC_PIECES.plus_utile(item_data, player_index)
		and ETHMC_PIECES.est_demontable(item_data))


# Le bouton « Démonter » du jeu se mettait à côté de « Bannir » et l'écrasait
# (« nnir »). Comme pour « Installer » : on le garde ACTIF mais CACHÉ (le
# raccourci R / B l'utilise toujours), et on affiche notre petite ligne
# au-dessus du prix à la place :   [R] Démonter [pièce méca] +1   20 [mat.]
func _ethmc_montrer_demonter() -> void:
	_dismantle_button.activate()
	_dismantle_button.hide()
	_ethmc_mode_demonter = true
	# Coop : pas de ligne dans la carte (rappel dans la fenêtre de l'objet)
	if not RunData.is_coop_run:
		_ethmc_montrer_astuce()


func deactivate() -> void:
	.deactivate()
	_ethmc_cacher_astuce()


func update_color() -> void:
	.update_color()
	_ethmc_colorer_astuce()


func ethmc_prix() -> int:
	return ETHMC_PIECES.prix_installation(value, player_index)


# Peut-on installer CET objet maintenant ? (bouton, raccourci R / B)
func ethmc_installable() -> bool:
	return (item_data != null
		and ETHMC_PIECES.peut_installer(item_data, player_index))


# -----------------------------------------------------------------------------
#  « Installer » : un RACCOURCI, comme les actions du jeu, rappelé par une
#  petite ligne DANS la carte, juste au-dessus du prix (dans la zone vide :
#  rien ne bouge, ni la carte, ni les boutons dessous) :
#      [R]  Installer  [icône de la pièce] +2   25 [matériaux]
#  La touche affichée est celle de « Démonter » (R au clavier, B à la
#  manette) : une seule à la fois, elle suit l'appareil utilisé grâce au
#  script InputIcon du jeu. La ligne se clique aussi à la souris.
#  Un objet installable n'est jamais démontable (et inversement) : le
#  raccourci de « Démonter » est libre pour lui (voir extensions/shop.gd).
# -----------------------------------------------------------------------------
const ETHMC_SCRIPT_TOUCHE = preload("res://ui/hud/ui_input_icon.gd")
var _ethmc_astuce: HBoxContainer = null
var _ethmc_astuce_piece: TextureRect = null
var _ethmc_astuce_points: Label = null
var _ethmc_astuce_prix: Label = null
var _ethmc_astuce_texte: Label = null
# La même ligne sert à deux choses : false = « Installer », true = « Démonter »
var _ethmc_mode_demonter: = false


func _ethmc_prix_astuce() -> int:
	return get_dismantle_price() if _ethmc_mode_demonter else ethmc_prix()


func _ethmc_montrer_astuce() -> void:
	if _ethmc_astuce == null:
		_ethmc_creer_astuce()
	if _ethmc_mode_demonter:
		_ethmc_astuce_texte.text = tr("ETHMC_DEMONTER_RACCOURCI")
		_ethmc_astuce_piece.texture = MECA_PART_ICON   # l'icône du jeu
		_ethmc_astuce_points.text = "+1"
	else:
		_ethmc_astuce_texte.text = tr("ETHMC_INSTALLER_RACCOURCI")
		_ethmc_astuce_piece.texture = ETHMC_PIECES.icone(ETHMC_PIECES.piece_de(item_data, player_index))
		_ethmc_astuce_points.text = "+" + str(ETHMC_PIECES.points_objet(item_data))
	_ethmc_astuce_prix.text = str(_ethmc_prix_astuce())
	_ethmc_colorer_astuce()
	_ethmc_astuce.show()


func _ethmc_cacher_astuce() -> void:
	if _ethmc_astuce != null:
		_ethmc_astuce.hide()


func _ethmc_colorer_astuce() -> void:
	if _ethmc_astuce_prix == null:
		return
	var assez = RunData.get_player_currency(player_index) >= _ethmc_prix_astuce()
	var couleur = Color.white if assez else Color(1, 0.3, 0.3)
	_ethmc_astuce_prix.add_color_override("font_color", couleur)
	_ethmc_astuce_prix.set_meta(ButtonWithIcon.META_FOCUS_FONT_COLOR_KEY, couleur)


func _ethmc_creer_astuce() -> void:
	var police = _item_description.get_node("HBoxContainer/ScrollContainer/VBoxContainer/Category").get_font("font")
	_ethmc_astuce = HBoxContainer.new()
	_ethmc_astuce.name = "EthmcAstuceInstaller"
	_ethmc_astuce.alignment = BoxContainer.ALIGN_CENTER
	_ethmc_astuce.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# La touche (R / B), avec le script du jeu qui suit l'appareil
	var touche = TextureRect.new()
	touche.set_script(ETHMC_SCRIPT_TOUCHE)
	touche.input_string = "ui_coop_ban"
	touche.player_index = player_index
	touche.expand = true
	touche.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	touche.rect_min_size = Vector2(32, 32)
	var texte = Label.new()
	_ethmc_astuce_texte = texte
	_ethmc_astuce_piece = TextureRect.new()
	_ethmc_astuce_piece.expand = true
	_ethmc_astuce_piece.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ethmc_astuce_piece.rect_min_size = Vector2(30, 30)
	_ethmc_astuce_points = Label.new()
	var espace = Control.new()
	espace.rect_min_size = Vector2(14, 0)
	_ethmc_astuce_prix = Label.new()
	var materiaux = _button.gold_icon.duplicate()
	materiaux.expand = true
	materiaux.rect_min_size = Vector2(26, 26)
	for n in [texte, _ethmc_astuce_points, _ethmc_astuce_prix]:
		n.add_font_override("font", police)
		n.valign = Label.VALIGN_CENTER
	# Alignement : toutes les icônes à la MÊME taille, centrées verticalement
	# sur la ligne (sinon chacune garde sa taille d'origine et se colle en
	# haut ou en bas) ; les textes prennent toute la hauteur, centrés
	materiaux.margin_left = 0
	materiaux.margin_right = 0
	materiaux.margin_top = 0
	materiaux.margin_bottom = 0
	materiaux.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for icone in [touche, _ethmc_astuce_piece, materiaux]:
		icone.rect_min_size = Vector2(30, 30)
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for n in [texte, _ethmc_astuce_points, _ethmc_astuce_prix]:
		n.size_flags_vertical = Control.SIZE_FILL
	# Au survol / focus, le bouton du prix (ButtonWithIcon) INVERSE la couleur
	# de tous les textes qu'il contient (blanc -> noir) pour qu'ils restent
	# lisibles sur son fond devenu clair. Nos textes sont dans ce bouton mais
	# dessinés AU-DESSUS, sur le fond noir de la carte : on lui dit d'utiliser
	# notre couleur au focus (le jeu prévoit ce réglage : une « meta »)
	for n in [texte, _ethmc_astuce_points]:
		n.set_meta(ButtonWithIcon.META_FOCUS_FONT_COLOR_KEY, Color.white)
	for n in [touche, texte, _ethmc_astuce_piece, _ethmc_astuce_points, espace, _ethmc_astuce_prix, materiaux]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ethmc_astuce.add_child(n)
	var _e = _ethmc_astuce.connect("gui_input", self, "_ethmc_clic_astuce")
	# HORS de la mise en page : enfant du bouton du prix (un Button n'est pas
	# un conteneur, il ne range pas ses enfants et ne grandit pas pour eux).
	# Ancré au-dessus de lui et centré : il suit le bouton tout seul (ancres),
	# et s'il est plus large, il déborde des DEUX côtés (grow BOTH).
	# Dans une colonne (VBoxContainer), même une petite ligne de plus agrandit
	# la carte : c'est ce qui décalait les cartes.
	_button.add_child(_ethmc_astuce)
	_ethmc_astuce.anchor_left = 0.0
	_ethmc_astuce.anchor_right = 1.0
	_ethmc_astuce.anchor_top = 0.0
	_ethmc_astuce.anchor_bottom = 0.0
	_ethmc_astuce.margin_left = 0.0
	_ethmc_astuce.margin_right = 0.0
	_ethmc_astuce.margin_top = -42.0
	_ethmc_astuce.margin_bottom = -6.0
	_ethmc_astuce.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_ethmc_astuce.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _ethmc_clic_astuce(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == BUTTON_LEFT:
		if _ethmc_mode_demonter:
			._on_DismantleButton_pressed()   # le démontage du jeu
		else:
			_ethmc_on_installer()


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
