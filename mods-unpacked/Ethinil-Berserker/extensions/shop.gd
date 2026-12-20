extends "res://ui/menus/shop/shop.gd"

# =============================================================================
#  Boutique (solo) : bouton « Évolution » de la hache du Berserker.
#
#  Mise en page de la zone des armes pour le Berserker (une seule arme) :
#    [ hache  hache ][ bouton bouton ]
#    [ hache  hache ][                ]   (bouton centré sur les 2 rangées)
#  - la hache est une VRAIE case de l'inventaire, juste plus grande : on
#    règle la taille des cases de la grille (element_size, inventory.gd) à
#    2 cases + l'écart ; survol, fiche et tri marchent comme d'habitude ;
#  - la zone passe à 4 colonnes (le jeu en met 3), celle des objets à 8
#    (le jeu en met 9) ;
#  - le bouton est posé PAR-DESSUS la place libre, sans être dans la grille
#    (chaque case de la grille est liée à une vraie arme).
#
#  Le jeu recalcule les colonnes à chaque changement d'armes
#  (_resize_weapons_container, branché sur le signal elements_changed).
#  Nous nous branchons sur le même signal APRÈS lui : Godot appelle les
#  fonctions dans l'ordre où elles ont été branchées, on passe donc en
#  dernier et notre réglage n'est jamais écrasé.
#
#  La logique de l'évolution (seuils, malédiction, remplacement de l'arme)
#  est dans content/ethbk_evolution.gd, partagée avec la boutique coop
#  (extensions/coop_shop.gd : là, le bouton est dans la fiche de la hache).
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const ETHBK_PRIX = preload("res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_prix_evolution.gd")
const ETHBK_SCENE_BOUTON = "res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_bouton.tscn"
const ETHBK_SCENE_FENETRE = "res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_fenetre_evolution.tscn"

# La hache occupe 2 x 2 cases
const ETHBK_CASES_HACHE = 2
# Colonnes de la zone des armes et de celle des objets (le jeu : 3 et 9)
const ETHBK_COLONNES_ARMES = 4
const ETHBK_COLONNES_OBJETS = 8

var ethbk_bouton = null
var ethbk_prix = null     # le prix écrit sous le bouton (content/ui/ethbk_prix_evolution.gd)
var ethbk_fenetre = null


# Godot 3 : le _ready du jeu est appelé d'abord, puis le nôtre (pas de « . »)
func _ready() -> void:
	if RunData.get_player_count() != 1:
		return
	# Lot B : tout porteur de la hache-démon (quête), pas seulement le Berserker
	if ETHBK_EVOLUTION.hache(0) == null:
		return

	var gear = _get_gear_container(0)
	var zone = gear.weapons_container

	# 1) Grande case : 2 cases + l'écart entre elles (96 x 2 + 10 = 202)
	var case: Vector2 = zone._element_size
	var ecart = zone._elements.get_constant("hseparation")
	zone._elements.element_size = case * ETHBK_CASES_HACHE + Vector2(ecart, ecart) * (ETHBK_CASES_HACHE - 1)
	# Branché APRÈS le jeu sur le même signal : on repasse après lui
	var _e = zone.connect("elements_changed", self, "ethbk_mise_en_page")
	# Le jeu a déjà créé la case de la hache en petit : on la recrée
	gear.set_weapons_data(RunData.get_player_weapons(0))

	# 2) Le bouton
	ethbk_bouton = load(ETHBK_SCENE_BOUTON).instance()
	ethbk_bouton.text_key = "ETHBK_EVOLUTION"
	# Il pulse dès qu'on peut évoluer (assez d'âmes, ou en complétant)
	ethbk_bouton.pulse_when_enabled = true
	# ScrollSizeContainer est un simple Control : ses enfants se placent
	# librement (pas de rangement automatique comme dans un Container)
	zone._scroll_size_container.add_child(ethbk_bouton)
	_e = ethbk_bouton.connect("pressed", self, "ethbk_evoluer")
	ethbk_prix = ETHBK_PRIX.creer(zone._scroll_size_container)
	# La taille de la zone n'est connue qu'après la mise en page
	_e = zone._scroll_size_container.connect("resized", self, "ethbk_placer_bouton")
	# La grille range ses cases plus tard (à son tour) : on se replace après
	_e = zone._elements.connect("sort_children", self, "ethbk_placer_bouton_differe")
	ethbk_mise_en_page()
	ethbk_maj_bouton()


# Colonnes des zones armes / objets, puis le bouton.
# DIFFÉRÉ : set_weapons_data du jeu rappelle _on_weapons_changed (qui remet
# 3 colonnes) juste APRÈS le signal. En attendant la fin de l'image, on est
# sûr de passer après tous les réglages du jeu.
func ethbk_mise_en_page() -> void:
	call_deferred("ethbk_appliquer_colonnes")


func ethbk_appliquer_colonnes() -> void:
	var gear = _get_gear_container(0)
	gear.weapons_container.reserve_column_count = ETHBK_COLONNES_ARMES
	gear.items_container.reserve_column_count = ETHBK_COLONNES_OBJETS
	ethbk_placer_bouton_differe()


func ethbk_placer_bouton_differe() -> void:
	call_deferred("ethbk_placer_bouton")


# Première case (non supprimée) de la zone des armes : celle de la hache
func ethbk_case_hache() -> Control:
	var zone = _get_gear_container(0).weapons_container
	for enfant in zone._elements.get_children():
		if not enfant.is_queued_for_deletion():
			return enfant
	return null


# Place le bouton à droite de la case de la hache, centré sur sa hauteur.
# Calculé depuis la position RÉELLE de la case (pas de valeur en dur).
func ethbk_placer_bouton() -> void:
	if ethbk_bouton == null:
		return
	var zone = _get_gear_container(0).weapons_container
	var cadre: Control = zone._scroll_size_container
	var ecart = zone._elements.get_constant("hseparation")
	var gauche = zone._element_size.x + ecart
	var centre_y = cadre.rect_size.y / 2.0
	var hache = ethbk_case_hache()
	if hache == null or hache.get_global_rect().size.x < 1.0:
		# Case pas encore rangée : estimation, corrigée au prochain rangement
		gauche = zone._elements.element_size.x + ecart
	else:
		var r = hache.get_global_rect()
		var origine = cadre.rect_global_position
		gauche = r.position.x - origine.x + r.size.x + ecart
		centre_y = r.position.y - origine.y + r.size.y / 2.0
	var largeur = ETHBK_PRIX.largeur_visible(cadre, gauche)
	if largeur <= 0:
		return
	# Le bouton et son prix, l'un sous l'autre (content/ui/ethbk_prix_evolution.gd)
	ETHBK_PRIX.ranger(ethbk_bouton, ethbk_prix, gauche, largeur, cadre.rect_size.y, centre_y, cadre.rect_size.y)


# Texte et état du bouton (voir ETHBK_EVOLUTION.etat) :
#  - pas de hache : grisé ;
#  - dernier stade : caché (il n'y a plus rien à faire évoluer) ;
#  - pas assez d'âmes : « âmes / seuil » (grisé, sauf en version de test) ;
#  - assez d'âmes : « Évolution », cliquable.
func ethbk_maj_bouton() -> void:
	if ethbk_bouton == null:
		return
	var e = ETHBK_EVOLUTION.etat(0)
	ETHBK_PRIX.maj(ethbk_prix, e)
	# Le texte a pu changer de largeur : on range à nouveau
	ethbk_placer_bouton_differe()
	if not e.a_hache:
		ethbk_bouton.visible = true
		ethbk_bouton.disabled = true
		return
	if e.dernier:
		# visible = false : le bouton n'est plus dessiné et ne reçoit plus ni
		# survol, ni clic, ni focus (manette)
		ethbk_bouton.disabled = true
		ethbk_bouton.visible = false
		return
	ethbk_bouton.visible = true
	if e.pret:
		ethbk_bouton.set_text_key("ETHBK_EVOLUTION")
	else:
		ethbk_bouton.show_text(ETHBK_EVOLUTION.texte(e))
	ethbk_bouton.disabled = not e.possible


# Clic sur « Évolution » : on ouvre la fenêtre d'évolution par-dessus toute
# la boutique (dernier enfant = dessiné au-dessus des autres). L'évolution
# n'a lieu que si le joueur confirme.
func ethbk_evoluer() -> void:
	if ethbk_fenetre != null:
		return
	ethbk_fenetre = load(ETHBK_SCENE_FENETRE).instance()
	add_child(ethbk_fenetre)
	# La boutique est un simple Control : on étire la fenêtre à sa taille
	ethbk_fenetre.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	var _e = ethbk_fenetre.connect("confirmee", self, "ethbk_fenetre_confirmee")
	_e = ethbk_fenetre.connect("annulee", self, "ethbk_fenetre_fermer")
	ethbk_fenetre.ouvrir(0, false)


func ethbk_fenetre_confirmee(player_index: int) -> void:
	var nouvelle = ETHBK_EVOLUTION.evoluer(self, player_index)
	# La cinématique d'évolution, puis la fiche révélée : la fenêtre émet
	# « cinematique_finie » quand le joueur la ferme
	if nouvelle != null and ethbk_fenetre != null:
		var fenetre = ethbk_fenetre
		fenetre.jouer_cinematique(nouvelle)
		yield(fenetre, "cinematique_finie")
	ethbk_fenetre_fermer(player_index)


func ethbk_fenetre_fermer(player_index: int) -> void:
	if ethbk_fenetre != null:
		ethbk_fenetre.queue_free()
		ethbk_fenetre = null
	ethbk_maj_bouton()
	# Le focus revient au bouton (manette), ou à la hache s'il est caché
	if ethbk_bouton != null and ethbk_bouton.visible:
		Utils.focus_player_control(ethbk_bouton, player_index)
	else:
		var hache = ethbk_case_hache()
		if hache != null:
			Utils.focus_player_control(hache, player_index)
