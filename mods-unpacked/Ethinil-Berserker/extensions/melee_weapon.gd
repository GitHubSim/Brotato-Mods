extends "res://weapons/melee/melee_weapon.gd"

# =============================================================================
#  TOURBILLON DE RAGE pour TOUTES les armes de mêlée du Berserker (18/12)
#
#  Même principe que le cyclone de la hache-démon (ethbk_soulreaver.gd) :
#  pendant la rage, le jeu ne lance plus de coups ; chaque arme tourne à
#  360° autour du Berserker et frappe tout ce qu'elle touche. Un tour dure le
#  temps de recharge de l'arme × ETHBK_RG_LENTEUR (borné). Chaque arme garde son propre angle
#  de départ (sa place autour du perso) : elles ne se superposent pas.
#
#  La hache-démon a déjà SON cyclone (réglé aux petits oignons) : on la
#  laisse tranquille. Elle hérite aussi de ce script (elle « extends »
#  melee_weapon.gd), d'où le test ethbk_rg_est_hache().
#
#  Seulement pour le Berserker (pas les autres persos en rage, s'il y en a).
#
#  Godot 3 : _physics_process du jeu (weapon.gd) est appelé AVANT le nôtre,
#  automatiquement : on écrase la position de l'arme après lui.
#  Les noms commencent par ethbk_rg_ / ETHBK_RG_ : dans une chaîne de
#  scripts, deux scripts ne peuvent pas avoir une variable ou une constante
#  du même nom (la hache en a déjà, en ethbk_ / ETHBK_).
# =============================================================================

const ETHBK_RG_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")

const ETHBK_RG_RAYON_MIN = 24.0       # distance minimale centre -> manche (px)
const ETHBK_RG_ZONE_INTERIEURE = 10.0 # la zone de coups va jusqu'ici (px du centre)
# Lenteur du tourbillon : un tour dure LENTEUR fois le temps de recharge de
# l'arme. 1.0 = un coup par recharge, comme hors rage (trop facile : chaque
# tour touche TOUS les ennemis autour). 2.0 = deux fois moins de coups.
# C'est LE réglage d'équilibrage du tourbillon.
const ETHBK_RG_LENTEUR = 2.0
const ETHBK_RG_TOUR_MIN = 0.6         # durée d'un tour, bornée (s)
const ETHBK_RG_TOUR_MAX = 2.4
const ETHBK_RG_POUSSEE_RAGE = 5       # Poussée en plus pendant le tourbillon

var ethbk_rg_orbite = false
var ethbk_rg_angle = 0.0
var ethbk_rg_tours = 0
var ethbk_rg_position_avant = Vector2.ZERO
var ethbk_rg_sprite_position_avant = Vector2.ZERO
var ethbk_rg_sprite_rotation_avant = 0.0
var ethbk_rg_zone = null
var ethbk_rg_zone_forme_avant = null
var ethbk_rg_zone_position_avant = Vector2.ZERO
var ethbk_rg_rayon = ETHBK_RG_RAYON_MIN
# Un ennemi qui reste DANS la zone de coups (collé au Berserker, au
# centre du tourbillon) n'est touché qu'une fois : le jeu ne frappe qu'à
# l'ENTRÉE dans la zone (le signal area_entered de la Hurtbox ennemie).
# Vider ignored_objects ne suffit pas. À chaque nouveau tour, on éteint
# donc la zone une image, puis on la rallume : les ennemis dedans y
# « entrent » à nouveau et sont frappés.
var ethbk_rg_reactiver = false

# Le moment où la rage a commencé, noté sur le Berserker (méta) par la
# première arme qui part en tourbillon : toutes les armes partent de cette
# même horloge, donc gardent leur écart même si elles démarrent un peu après.
const ETHBK_RG_META_DEBUT = "ethbk_rg_debut_tourbillon"


# La hache-démon a son propre cyclone (ethbk_soulreaver.gd)
func ethbk_rg_est_hache() -> bool:
	return has_method("ethbk_commencer_orbite")


func ethbk_rg_rage() -> bool:
	if ethbk_rg_est_hache() or player_index < 0:
		return false
	return ETHBK_RG_COMMUN.est_berserker(player_index) and ETHBK_RG_COMMUN.en_rage(self, player_index)


# Pendant la rage, le jeu ne lance plus de coups : c'est le tourbillon qui frappe
func should_shoot() -> bool:
	if ethbk_rg_orbite or ethbk_rg_rage():
		return false
	return .should_shoot()


func _physics_process(_delta: float) -> void:
	if ethbk_rg_est_hache():
		return
	var rage = ethbk_rg_rage()
	# On attend la fin du coup en cours (sinon son animation se battrait
	# avec le tourbillon)
	if rage and not ethbk_rg_orbite and not _is_shooting:
		ethbk_rg_commencer()
	elif not rage and ethbk_rg_orbite:
		ethbk_rg_finir()
	if ethbk_rg_orbite:
		ethbk_rg_tourner(_delta)


func ethbk_rg_commencer() -> void:
	ethbk_rg_orbite = true
	ethbk_rg_position_avant = position
	ethbk_rg_sprite_position_avant = sprite.position
	ethbk_rg_sprite_rotation_avant = sprite.rotation
	sprite.rotation = 0.0
	ethbk_rg_angle = ethbk_rg_angle_de_depart()
	ethbk_rg_tours = 0
	ethbk_rg_etirer_zone()
	ethbk_rg_nouveau_tour()
	enable_hitbox()
	set_shooting(true)


func ethbk_rg_finir() -> void:
	ethbk_rg_orbite = false
	ethbk_rg_reactiver = false
	if is_instance_valid(_parent) and _parent.has_meta(ETHBK_RG_META_DEBUT):
		_parent.remove_meta(ETHBK_RG_META_DEBUT)
	disable_hitbox()
	set_shooting(false)
	if ethbk_rg_zone != null and is_instance_valid(ethbk_rg_zone):
		ethbk_rg_zone.shape = ethbk_rg_zone_forme_avant
		ethbk_rg_zone.position = ethbk_rg_zone_position_avant
	position = ethbk_rg_position_avant
	sprite.position = ethbk_rg_sprite_position_avant
	sprite.rotation = ethbk_rg_sprite_rotation_avant


func ethbk_rg_duree_tour() -> float:
	return clamp(current_stats.cooldown / 60.0 * ETHBK_RG_LENTEUR, ETHBK_RG_TOUR_MIN, ETHBK_RG_TOUR_MAX)


# Places réparties : avec n armes qui tournoient, la k-ième part à k × 360°/n
# (2 armes : face à face, 4 armes : en croix…). On avance ensuite chaque
# arme du chemin qu'elle aurait fait depuis le début de la rage.
func ethbk_rg_angle_de_depart() -> float:
	var armes = []
	for arme in _parent.current_weapons:
		if is_instance_valid(arme) and arme.has_method("ethbk_rg_rage") and not arme.ethbk_rg_est_hache():
			armes.append(arme)
	var rang = max(0, armes.find(self))
	var angle = TAU * rang / max(1, armes.size())
	var maintenant = OS.get_ticks_msec()
	if not _parent.has_meta(ETHBK_RG_META_DEBUT):
		_parent.set_meta(ETHBK_RG_META_DEBUT, maintenant)
	var ecoule = (maintenant - int(_parent.get_meta(ETHBK_RG_META_DEBUT))) / 1000.0
	return angle + TAU * ecoule / ethbk_rg_duree_tour()


func ethbk_rg_tourner(delta: float) -> void:
	if not is_instance_valid(_parent):
		return
	# La zone éteinte au début du tour (image précédente) se rallume
	if ethbk_rg_reactiver:
		ethbk_rg_reactiver = false
		_hitbox.enable()
	ethbk_rg_angle += TAU / ethbk_rg_duree_tour() * delta
	var tours = int(floor(ethbk_rg_angle / TAU))
	if tours != ethbk_rg_tours:
		ethbk_rg_tours = tours
		ethbk_rg_nouveau_tour()
	# Manche vers lui, lame vers l'extérieur
	var dir = Vector2(cos(ethbk_rg_angle), sin(ethbk_rg_angle))
	global_position = _parent.global_position + dir * ethbk_rg_rayon
	global_rotation = ethbk_rg_angle
	_hitbox.set_knockback(dir, current_stats.knockback + ETHBK_RG_POUSSEE_RAGE, current_stats.knockback_piercing)


# Nouveau tour : nouvelle attaque pour le jeu, les ennemis déjà touchés
# peuvent l'être à nouveau
func ethbk_rg_nouveau_tour() -> void:
	_hitbox.ignored_objects.clear()
	_hitbox.disable()
	ethbk_rg_reactiver = true
	if _shooting_behavior != null and _shooting_behavior.has_method("_get_next_attack_id"):
		_hitbox.player_attack_id = _shooting_behavior._get_next_attack_id()


# Portée : on éloigne l'arme pour que le bout de sa zone de coups arrive à
# sa Portée, puis on étire la zone vers le Berserker (sur une COPIE de la
# forme : la forme d'origine est partagée par toutes les armes du même type)
func ethbk_rg_etirer_zone() -> void:
	ethbk_rg_zone = _hitbox.get_node_or_null("Collision")
	if ethbk_rg_zone == null or not (ethbk_rg_zone.shape is RectangleShape2D):
		ethbk_rg_zone = null
		ethbk_rg_rayon = ETHBK_RG_RAYON_MIN
		return
	ethbk_rg_zone_forme_avant = ethbk_rg_zone.shape
	ethbk_rg_zone_position_avant = ethbk_rg_zone.position
	var forme0 = ethbk_rg_zone_forme_avant as RectangleShape2D
	var bord = sprite.position.x + (_hitbox.position.x + ethbk_rg_zone.position.x + forme0.extents.x) * sprite.scale.x
	ethbk_rg_rayon = max(ETHBK_RG_RAYON_MIN, current_stats.max_range - bord)
	var interieur = ETHBK_RG_ZONE_INTERIEURE - ethbk_rg_rayon
	var forme = ethbk_rg_zone_forme_avant.duplicate()
	forme.extents.x = (bord - interieur) / 2.0 / sprite.scale.x
	ethbk_rg_zone.shape = forme
	ethbk_rg_zone.position.x = ((bord + interieur) / 2.0 - sprite.position.x) / sprite.scale.x - _hitbox.position.x
