extends "res://ui/menus/shop/coop_shop.gd"

# =============================================================================
#  Boutique COOP de 8R0-DR1LL.
#
#  La boutique solo (shop.gd) et la boutique coop (coop_shop.gd) sont deux
#  scripts différents, qui héritent tous les deux de base_shop.gd. Ce qu'on
#  a ajouté à la boutique solo (extensions/shop.gd) n'existe donc pas ici :
#  il faut l'ajouter aussi pour la coop. Même méthode que le bouton
#  « Évolution » du Berserker en coop.
#
#  Chaque joueur 8R0-DR1LL a SON bouton, SA fenêtre et SA cinématique, dans
#  SA colonne, avec SA manette. Rien n'est partagé : les dictionnaires
#  ci-dessous sont rangés par numéro de joueur (player_index), et toutes
#  les données du mecha sont dans les données de ce joueur (RunData). Deux
#  joueurs peuvent donc réparer, rafistoler ou assembler EN MÊME TEMPS.
#
#  LOT COOP 1 : raccourci Installer / Démonter (voir plus bas).
#  LOT COOP 2 : bouton du mecha, fenêtre et cinématique dans la colonne.
# =============================================================================

const ETHMC_PIECES_COOP = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")
const ETHMC_BOUTON_COOP = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_bouton_mecha.gd")
const ETHMC_SCENE_FENETRE_COOP = "res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_fenetre_mecha.tscn"
const ETHMC_CINEMATIQUE_COOP = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/cinematique/ethmc_cinematique.gd")
const ETHMC_TAS_COOP = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_tas.gd")

# Largeur du bouton par rapport à sa hauteur (la colonne est étroite : il
# fait la hauteur de la zone des armes, et un peu plus large que haut)
const ETHMC_PROPORTION_BOUTON = 2.2

# numéro du joueur -> son bouton / sa fenêtre ouverte / sa cinématique
var ethmc_boutons = {}
var ethmc_fenetres = {}
var ethmc_cinematiques = {}


# Godot 3 : le _ready du jeu (et ceux des autres mods) est appelé d'abord,
# puis le nôtre, sans avoir besoin d'écrire « ._ready() »
func _ready() -> void:
	for player_index in RunData.get_player_count():
		if ETHMC_PIECES_COOP.a_le_mecha(player_index):
			ethmc_creer_bouton(player_index)


# ---------------------------------------------------------------------------
#  Le BOUTON du mecha, à droite de l'arme du joueur
# ---------------------------------------------------------------------------
func ethmc_creer_bouton(player_index: int) -> void:
	var zone = _get_gear_container(player_index).weapons_container
	var bouton = ETHMC_BOUTON_COOP.new()
	bouton.player_index = player_index
	bouton.cote_a_cote = true
	# ScrollSizeContainer est un simple Control : ses enfants se placent
	# librement (pas de rangement automatique comme dans un Container)
	zone._scroll_size_container.add_child(bouton)
	ethmc_boutons[player_index] = bouton
	# binds = [player_index] : la fonction reçoit en plus le numéro du joueur
	var _e = bouton.connect("pressed", self, "ethmc_ouvrir_fenetre", [player_index])
	# La taille de la zone n'est connue qu'après la mise en page, et la
	# grille range ses cases plus tard : on se replace après chacune
	_e = zone._scroll_size_container.connect("resized", self, "ethmc_placer_bouton_differe", [player_index])
	_e = zone._elements.connect("sort_children", self, "ethmc_placer_bouton_differe", [player_index])
	_e = zone.connect("elements_changed", self, "ethmc_placer_bouton_differe", [player_index])
	ethmc_placer_bouton_differe(player_index)


func ethmc_placer_bouton_differe(player_index: int) -> void:
	call_deferred("ethmc_placer_bouton", player_index)


# Première case (non supprimée) de la zone des armes du joueur : son arme
func ethmc_case_arme(player_index: int) -> Control:
	var zone = _get_gear_container(player_index).weapons_container
	for enfant in zone._elements.get_children():
		if not enfant.is_queued_for_deletion():
			return enfant
	return null


# À droite de la case de l'arme, sur toute la hauteur de la zone des armes,
# un peu plus large que haut. Calculé depuis la position RÉELLE de la case.
func ethmc_placer_bouton(player_index: int) -> void:
	var bouton = ethmc_boutons.get(player_index)
	if bouton == null or not is_instance_valid(bouton):
		return
	var zone = _get_gear_container(player_index).weapons_container
	var cadre: Control = zone._scroll_size_container
	var ecart = zone._elements.get_constant("hseparation")
	var gauche = zone._element_size.x + ecart
	var hauteur = cadre.rect_size.y
	var arme = ethmc_case_arme(player_index)
	if arme != null and arme.get_global_rect().size.x >= 1.0:
		var r = arme.get_global_rect()
		gauche = r.position.x - cadre.rect_global_position.x + r.size.x + ecart
		hauteur = max(hauteur, r.size.y)
	var largeur = min(cadre.rect_size.x - gauche, hauteur * ETHMC_PROPORTION_BOUTON)
	if largeur <= 0 or hauteur <= 0:
		return
	bouton.rect_position = Vector2(gauche, 0)
	bouton.rect_size = Vector2(largeur, hauteur)


# ---------------------------------------------------------------------------
#  La FENÊTRE du mecha, dans la colonne du joueur
# ---------------------------------------------------------------------------

# Clic / A sur un tas de ferraille de l'inventaire : la fenêtre du mecha
# (au lieu de la fiche du tas)
func _on_element_pressed(element: InventoryElement, player_index: int, popup_focused: bool) -> void:
	._on_element_pressed(element, player_index, popup_focused)
	if element != null and ETHMC_TAS_COOP.est_un_tas(element.item):
		ethmc_ouvrir_fenetre(player_index)


func ethmc_ouvrir_fenetre(player_index: int) -> void:
	if ethmc_fenetres.has(player_index) or ethmc_cinematiques.has(player_index):
		return
	# Comme le jeu quand on ouvre autre chose : on rend la main au joueur
	# et on ferme la fiche d'objet ouverte dans sa colonne
	_popup_manager.reset_focus(player_index)
	var colonne = _get_coop_player_container(player_index)
	colonne.on_hide_focused_inventory_popup()
	var fenetre = load(ETHMC_SCENE_FENETRE_COOP).instance()
	# Dernier enfant du PanelContainer de la colonne : il est étiré à la
	# taille de la colonne et dessiné par-dessus son contenu
	colonne.add_child(fenetre)
	ethmc_fenetres[player_index] = fenetre
	var _e = fenetre.connect("fermee", self, "ethmc_fermer_fenetre")
	_e = fenetre.connect("assembler_demande", self, "ethmc_lancer_cinematique")
	fenetre.ouvrir(player_index, true)


func ethmc_fermer_fenetre(player_index: int) -> void:
	if ethmc_fenetres.has(player_index):
		var fenetre = ethmc_fenetres[player_index]
		# Un rafistolage a été fait : tas, arme, stats et boutons
		# « Installer » ont pu changer
		if fenetre.a_change:
			ethmc_rafraichir(player_index)
		fenetre.queue_free()
		ethmc_fenetres.erase(player_index)
	# Manette : le focus de CE joueur revient sur son bouton
	var bouton = ethmc_boutons.get(player_index)
	if bouton != null and is_instance_valid(bouton):
		Utils.focus_player_control(bouton, player_index)


func ethmc_rafraichir(player_index: int) -> void:
	var equipement = _get_gear_container(player_index)
	equipement.set_items_data(RunData.get_player_items(player_index))
	equipement.set_weapons_data(RunData.get_player_weapons(player_index))
	_update_stats(player_index)
	_get_shop_items_container(player_index).reload_shop_items()
	ethmc_placer_bouton_differe(player_index)


# ---------------------------------------------------------------------------
#  La CINÉMATIQUE d'assemblage, dans la colonne du joueur
#  (elle change le stade elle-même, au moment de la révélation)
# ---------------------------------------------------------------------------
func ethmc_lancer_cinematique(player_index: int) -> void:
	if ethmc_cinematiques.has(player_index):
		return
	ethmc_fermer_fenetre(player_index)
	var cinematique = ETHMC_CINEMATIQUE_COOP.new()
	_get_coop_player_container(player_index).add_child(cinematique)
	ethmc_cinematiques[player_index] = cinematique
	var _e = cinematique.connect("terminee", self, "ethmc_fin_cinematique")
	cinematique.lancer(player_index)


# Quête 8R0-DR1LL : le mecha vient d'être assemblé au MK4 ? Alors la quête
# est accomplie (objectif « Custom » : c'est à nous de le dire au mod
# Quests). On le fait APRÈS la cinématique, pour que l'annonce s'affiche
# par-dessus la boutique et pas sous le film. Sans effet si c'est déjà fait.
const ETHMC_QUESTS_API_COOP = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")
const ETHMC_STADES_QUETE_COOP = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")


func ethmc_verifier_quete(player_index: int) -> void:
	if ETHMC_STADES_QUETE_COOP.stade(player_index) >= ETHMC_STADES_QUETE_COOP.SEUILS.size():
		ETHMC_QUESTS_API_COOP.accomplir(player_index, self)


# À la fin : on rafraîchit la colonne et on rouvre la fenêtre du mecha,
# pour voir le nouveau MK
func ethmc_fin_cinematique(player_index: int) -> void:
	ethmc_cinematiques.erase(player_index)
	ethmc_rafraichir(player_index)
	ethmc_ouvrir_fenetre(player_index)
	ethmc_verifier_quete(player_index)


# ---------------------------------------------------------------------------
#  LOT COOP 1 : raccourci « Démonter » (le même que « Bannir »)
#  Le jeu ne l'accepte que pour une arme mécanisée (base_shop.gd) : on
#  l'accepte AUSSI pour nos objets installables (il installe) et
#  démontables (pièce déjà réparée). Le reste (appui, relâchement, prix,
#  pièce méca gagnée) est fait par le jeu.
# ---------------------------------------------------------------------------
func _can_dismantle_with_shortcut(shop_item: ShopItem, player_index: int) -> bool:
	if ._can_dismantle_with_shortcut(shop_item, player_index):
		return true
	if shop_item == null or not is_instance_valid(shop_item):
		return false
	# Installer : le raccourci relâché appelle _on_DismantleButton_pressed,
	# que extensions/shop_item.gd détourne vers l'installation
	if shop_item.has_method("ethmc_installable") and shop_item.ethmc_installable():
		return true
	return shop_item.has_method("_ethmc_peut_demonter") and shop_item._ethmc_peut_demonter()
