extends "res://ui/menus/shop/shop.gd"

# =============================================================================
#  Boutique (solo) : le bouton « 8R0-DR1LL » et la fenêtre du mecha.
#
#  8R0-DR1LL n'a qu'une arme (Sparky, puis la MK-Gun) : dans la zone des
#  armes, la place à droite de sa case est vide. On y pose un bouton avec
#  une petite jauge vivante (content/ui/ethmc_bouton_mecha.gd). Un clic
#  ouvre la grande fenêtre du mecha (content/ui/ethmc_fenetre_mecha.tscn).
#
#  Le bouton est posé PAR-DESSUS la zone des armes, sans être dans sa grille
#  (chaque case de la grille est liée à une vraie arme). Sa place est
#  calculée depuis la position réelle de la case de l'arme, et recalculée
#  quand la zone change de taille ou range ses cases. Même méthode que le
#  bouton « Évolution » du Berserker.
#
#  Coop : pas encore (lot à venir).
# =============================================================================

const ETHMC_PIECES_BOUTIQUE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")
const ETHMC_BOUTON = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_bouton_mecha.gd")
const ETHMC_SCENE_FENETRE = "res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_fenetre_mecha.tscn"
const ETHMC_CINEMATIQUE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/cinematique/ethmc_cinematique.gd")
const ETHMC_TAS_BOUTIQUE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_tas.gd")

var ethmc_bouton = null
var ethmc_fenetre = null


# Godot 3 : le _ready du jeu (et ceux des autres mods) est appelé d'abord,
# puis le nôtre, sans avoir besoin d'écrire « ._ready() »
func _ready() -> void:
	if RunData.get_player_count() != 1:
		return
	if not ETHMC_PIECES_BOUTIQUE.a_le_mecha(0):
		return

	var zone = _get_gear_container(0).weapons_container
	ethmc_bouton = ETHMC_BOUTON.new()
	ethmc_bouton.player_index = 0
	# ScrollSizeContainer est un simple Control : ses enfants se placent
	# librement (pas de rangement automatique comme dans un Container)
	zone._scroll_size_container.add_child(ethmc_bouton)
	var _e = ethmc_bouton.connect("pressed", self, "ethmc_ouvrir_fenetre")
	# La taille de la zone n'est connue qu'après la mise en page
	_e = zone._scroll_size_container.connect("resized", self, "ethmc_placer_bouton_differe")
	# La grille range ses cases plus tard (à son tour) : on se replace après
	_e = zone._elements.connect("sort_children", self, "ethmc_placer_bouton_differe")
	ethmc_placer_bouton_differe()


# call_deferred : « à la fin de cette image ». On passe ainsi après tous
# les rangements du jeu, quand les cases ont leur vraie place.
func ethmc_placer_bouton_differe() -> void:
	call_deferred("ethmc_placer_bouton")


# Première case (non supprimée) de la zone des armes : celle de l'arme
func ethmc_case_arme() -> Control:
	var zone = _get_gear_container(0).weapons_container
	for enfant in zone._elements.get_children():
		if not enfant.is_queued_for_deletion():
			return enfant
	return null


# Le bouton occupe toute la place à droite de la case de l'arme, sur toute
# la hauteur de la zone (un carré d'environ 2 x 2 cases)
func ethmc_placer_bouton() -> void:
	if ethmc_bouton == null or not is_instance_valid(ethmc_bouton):
		return
	var zone = _get_gear_container(0).weapons_container
	var cadre: Control = zone._scroll_size_container
	var ecart = zone._elements.get_constant("hseparation")
	var gauche = zone._element_size.x + ecart
	var arme = ethmc_case_arme()
	if arme != null and arme.get_global_rect().size.x >= 1.0:
		var r = arme.get_global_rect()
		gauche = r.position.x - cadre.rect_global_position.x + r.size.x + ecart
	var largeur = cadre.rect_size.x - gauche
	var hauteur = cadre.rect_size.y
	if largeur <= 0 or hauteur <= 0:
		return
	# Un carré, collé à gauche, centré en hauteur
	var cote = min(largeur, hauteur)
	ethmc_bouton.rect_position = Vector2(gauche, (hauteur - cote) / 2.0)
	ethmc_bouton.rect_size = Vector2(cote, cote)


# Clic sur un élément de l'inventaire : si c'est un tas de ferraille, on
# ouvre la fenêtre du mecha (fonction ordinaire du jeu : on appelle d'abord
# sa version avec le point)
func _on_element_pressed(element: InventoryElement, player_index: int, popup_focused: bool) -> void:
	._on_element_pressed(element, player_index, popup_focused)
	if RunData.get_player_count() == 1 and element != null and ETHMC_TAS_BOUTIQUE.est_un_tas(element.item):
		ethmc_ouvrir_fenetre()


# Clic sur le bouton : la fenêtre par-dessus toute la boutique (dernier
# enfant = dessiné au-dessus des autres)
func ethmc_ouvrir_fenetre() -> void:
	if ethmc_fenetre != null:
		return
	ethmc_fenetre = load(ETHMC_SCENE_FENETRE).instance()
	add_child(ethmc_fenetre)
	# La boutique est un simple Control : on étire la fenêtre à sa taille
	ethmc_fenetre.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	var _e = ethmc_fenetre.connect("fermee", self, "ethmc_fermer_fenetre")
	_e = ethmc_fenetre.connect("assembler_demande", self, "ethmc_lancer_cinematique")
	ethmc_fenetre.ouvrir(0)


# « Assembler le MK2 » : on ferme la fenêtre, puis la cinématique joue
# par-dessus toute la boutique. C'est ELLE qui change le stade (au moment de
# la révélation). À la fin, on rafraîchit la boutique et on rouvre la
# fenêtre du mecha, pour voir le nouveau MK.
func ethmc_lancer_cinematique(player_index: int) -> void:
	ethmc_fermer_fenetre(player_index)
	var cinematique = ETHMC_CINEMATIQUE.new()
	add_child(cinematique)
	cinematique.lancer(player_index)
	var _e = cinematique.connect("terminee", self, "ethmc_fin_cinematique")


# Quête 8R0-DR1LL : le mecha vient d'être assemblé au MK4 ? Alors la quête
# est accomplie (objectif « Custom » : c'est à nous de le dire au mod
# Quests). On le fait APRÈS la cinématique, pour que l'annonce s'affiche
# par-dessus la boutique et pas sous le film. Sans effet si c'est déjà fait.
const ETHMC_QUESTS_API = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")
const ETHMC_STADES_QUETE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")


func ethmc_verifier_quete(player_index: int) -> void:
	if ETHMC_STADES_QUETE.stade(player_index) >= ETHMC_STADES_QUETE.SEUILS.size():
		ETHMC_QUESTS_API.accomplir(player_index, self)


func ethmc_fin_cinematique(player_index: int) -> void:
	var equipement = _get_gear_container(player_index)
	equipement.set_items_data(RunData.get_player_items(player_index))
	equipement.set_weapons_data(RunData.get_player_weapons(player_index))
	_update_stats(player_index)
	_get_shop_items_container(player_index).reload_shop_items()
	ethmc_ouvrir_fenetre()
	ethmc_verifier_quete(player_index)


func ethmc_fermer_fenetre(player_index: int) -> void:
	if ethmc_fenetre != null:
		# Un joker a été utilisé : les tas, l'arme (nouveau stade ?), les
		# stats et les boutons « Installer » (pièce finie ?) ont pu changer
		if ethmc_fenetre.a_change:
			var equipement = _get_gear_container(player_index)
			equipement.set_items_data(RunData.get_player_items(player_index))
			equipement.set_weapons_data(RunData.get_player_weapons(player_index))
			_update_stats(player_index)
			_get_shop_items_container(player_index).reload_shop_items()
		ethmc_fenetre.queue_free()
		ethmc_fenetre = null
	# Manette : le focus revient au bouton
	if ethmc_bouton != null and is_instance_valid(ethmc_bouton):
		Utils.focus_player_control(ethmc_bouton, player_index)


# Raccourci « Démonter » (B à la manette, R au clavier : le même raccourci
# que « Bannir »). Le jeu ne l'accepte que pour une arme mécanisée
# (base_shop.gd) : on l'accepte AUSSI pour nos objets démontables (pièce
# déjà réparée, voir extensions/shop_item.gd). Le reste (appui long, prix,
# pièce méca gagnée) est fait par le jeu.
func _can_dismantle_with_shortcut(shop_item: ShopItem, player_index: int) -> bool:
	if ._can_dismantle_with_shortcut(shop_item, player_index):
		return true
	if shop_item == null or not is_instance_valid(shop_item):
		return false
	# Démonter (objet dont la pièce est réparée) OU Installer (le raccourci
	# relâché appelle _on_DismantleButton_pressed, qui installe à la place)
	if shop_item.has_method("ethmc_installable") and shop_item.ethmc_installable():
		return true
	return shop_item.has_method("_ethmc_peut_demonter") and shop_item._ethmc_peut_demonter()
