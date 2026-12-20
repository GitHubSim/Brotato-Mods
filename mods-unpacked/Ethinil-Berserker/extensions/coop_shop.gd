extends "res://ui/menus/shop/coop_shop.gd"

# =============================================================================
#  Boutique COOP : évolution de la hache du Berserker.
#
#  Comme en solo, un bouton « Évolution » à droite de la hache, mais plus
#  petit : la hache garde une case normale, et le bouton fait la hauteur
#  d'une case (les colonnes coop sont étroites). Il est posé PAR-DESSUS la
#  place libre de la zone des armes (le Berserker n'a qu'une arme), sans
#  être dans la grille : chaque case de la grille est liée à une vraie arme.
#  Un bouton par joueur Berserker (chacun dans sa colonne).
#
#  Clic sur le bouton, ou A sur la hache (voir extensions/coop_item_popup.gd,
#  qui nous envoie le signal normal du jeu « item_combine_button_pressed ») :
#  la fenêtre d'évolution s'ouvre DANS la colonne de ce joueur (ce que la
#  hache va devenir, le prix) ; l'évolution n'a lieu que s'il confirme.
#  La logique est partagée avec la boutique solo : content/ethbk_evolution.gd.
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const ETHBK_PRIX = preload("res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_prix_evolution.gd")
const ETHBK_SCENE_BOUTON = "res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_bouton.tscn"
const ETHBK_SCENE_FENETRE = "res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_fenetre_evolution.tscn"

# Une fenêtre d'évolution ouverte par joueur (au plus une chacun)
var ethbk_fenetres = {}
# Le bouton de chaque joueur Berserker (numéro du joueur -> bouton)
var ethbk_boutons = {}
# Le prix écrit sous chaque bouton (content/ui/ethbk_prix_evolution.gd)
var ethbk_prix = {}


# Godot 3 : le _ready du jeu est appelé d'abord, puis le nôtre (pas de « . »)
func _ready() -> void:
	for player_index in RunData.get_player_count():
		# Lot B : tout porteur de la hache-démon (quête)
		if ETHBK_EVOLUTION.hache(player_index) != null:
			ethbk_creer_bouton(player_index)


func ethbk_creer_bouton(player_index: int) -> void:
	var zone = _get_gear_container(player_index).weapons_container
	var bouton = load(ETHBK_SCENE_BOUTON).instance()
	bouton.text_key = "ETHBK_EVOLUTION"
	# Il pulse dès qu'on peut évoluer (assez d'âmes, ou en complétant)
	bouton.pulse_when_enabled = true
	# À la manette, c'est A sur la hache qui ouvre la fenêtre : pas de focus
	bouton.focus_mode = Control.FOCUS_NONE
	# ScrollSizeContainer est un simple Control : ses enfants se placent
	# librement (pas de rangement automatique comme dans un Container)
	zone._scroll_size_container.add_child(bouton)
	ethbk_boutons[player_index] = bouton
	ethbk_prix[player_index] = ETHBK_PRIX.creer(zone._scroll_size_container)
	# binds = [player_index] : la fonction reçoit en plus le numéro du joueur
	var _e = bouton.connect("pressed", self, "ethbk_ouvrir_fenetre", [player_index])
	# La taille de la zone n'est connue qu'après la mise en page, et la
	# grille range ses cases plus tard : on se replace après chacune
	_e = zone._scroll_size_container.connect("resized", self, "ethbk_placer_bouton_differe", [player_index])
	_e = zone._elements.connect("sort_children", self, "ethbk_placer_bouton_differe", [player_index])
	_e = zone.connect("elements_changed", self, "ethbk_placer_bouton_differe", [player_index])
	ethbk_placer_bouton_differe(player_index)
	ethbk_maj_bouton(player_index)


func ethbk_placer_bouton_differe(player_index: int) -> void:
	call_deferred("ethbk_placer_bouton", player_index)


# Première case (non supprimée) de la zone des armes du joueur : la hache
func ethbk_case_hache(player_index: int) -> Control:
	var zone = _get_gear_container(player_index).weapons_container
	for enfant in zone._elements.get_children():
		if not enfant.is_queued_for_deletion():
			return enfant
	return null


# À droite de la case de la hache, de la même hauteur qu'elle (largeur
# selon les proportions de l'image du bouton). Calculé depuis la position
# RÉELLE de la case (pas de valeur en dur).
func ethbk_placer_bouton(player_index: int) -> void:
	var bouton = ethbk_boutons.get(player_index)
	var hache = ethbk_case_hache(player_index)
	if bouton == null or hache == null:
		return
	var r = hache.get_global_rect()
	if r.size.x < 1.0:
		return
	var zone = _get_gear_container(player_index).weapons_container
	var cadre: Control = zone._scroll_size_container
	var ecart = zone._elements.get_constant("hseparation")
	var gauche = r.position.x - cadre.rect_global_position.x + r.size.x + ecart
	var dispo = ETHBK_PRIX.largeur_visible(cadre, gauche)
	if dispo <= 0.0:
		return
	# Le bouton et son prix, l'un sous l'autre, dans la hauteur de la case de
	# la hache (content/ui/ethbk_prix_evolution.gd)
	var centre_y = r.position.y - cadre.rect_global_position.y + r.size.y / 2.0
	ETHBK_PRIX.ranger(bouton, ethbk_prix.get(player_index), gauche, dispo, r.size.y, centre_y, cadre.rect_size.y)


# Texte et état du bouton (voir ETHBK_EVOLUTION.etat) : caché au dernier
# stade ; « âmes / seuil » ou « Évolution » ; grisé si pas possible.
func ethbk_maj_bouton(player_index: int) -> void:
	var bouton = ethbk_boutons.get(player_index)
	if bouton == null:
		return
	var e = ETHBK_EVOLUTION.etat(player_index)
	ETHBK_PRIX.maj(ethbk_prix.get(player_index), e)
	ethbk_placer_bouton_differe(player_index)
	bouton.visible = e.a_hache and not e.dernier
	if not bouton.visible:
		return
	if e.pret:
		bouton.set_text_key("ETHBK_EVOLUTION")
	else:
		bouton.show_text(ETHBK_EVOLUTION.texte(e))
	bouton.disabled = not e.possible


# A sur la hache (fiche coop) : le signal de Combiner arrive ici
func _on_item_combine_button_pressed(weapon_data: WeaponData, player_index: int) -> void:
	if not ETHBK_EVOLUTION.est_hache(weapon_data):
		._on_item_combine_button_pressed(weapon_data, player_index)
		return
	ethbk_ouvrir_fenetre(player_index)


func ethbk_ouvrir_fenetre(player_index: int) -> void:
	# Comme une vraie combinaison : on rend la main au joueur et on ferme la
	# fiche de la hache ; puis on ouvre la fenêtre d'évolution DANS sa colonne
	_popup_manager.reset_focus(player_index)
	var colonne = _get_coop_player_container(player_index)
	colonne.on_hide_focused_inventory_popup()
	if ethbk_fenetres.has(player_index):
		return
	var fenetre = load(ETHBK_SCENE_FENETRE).instance()
	# Dernier enfant du PanelContainer : il est étiré à la taille de la
	# colonne et dessiné par-dessus son contenu
	colonne.add_child(fenetre)
	ethbk_fenetres[player_index] = fenetre
	var _e = fenetre.connect("confirmee", self, "ethbk_fenetre_confirmee")
	_e = fenetre.connect("annulee", self, "ethbk_fenetre_fermer")
	fenetre.ouvrir(player_index, true)


func ethbk_fenetre_confirmee(player_index: int) -> void:
	var nouvelle = ETHBK_EVOLUTION.evoluer(self, player_index)
	# La cinématique d'évolution, puis la fiche révélée : la fenêtre émet
	# « cinematique_finie » quand le joueur la ferme
	if nouvelle != null and ethbk_fenetres.has(player_index):
		var fenetre = ethbk_fenetres[player_index]
		fenetre.jouer_cinematique(nouvelle)
		yield(fenetre, "cinematique_finie")
	ethbk_fenetre_fermer(player_index)


func ethbk_fenetre_fermer(player_index: int) -> void:
	if ethbk_fenetres.has(player_index):
		ethbk_fenetres[player_index].queue_free()
		ethbk_fenetres.erase(player_index)
	ethbk_maj_bouton(player_index)
	ethbk_placer_bouton_differe(player_index)
	# Le focus revient sur la hache de ce joueur (sa manette)
	var hache = ETHBK_EVOLUTION.hache(player_index)
	if hache != null:
		var elements = _get_gear_container(player_index).weapons_container._elements
		var case = _get_weapon_element(elements, hache)
		if case != null:
			Utils.focus_player_control(case, player_index)
