extends "res://weapons/melee/melee_weapon.gd"

# =============================================================================
#  La Faucheuse d'âmes (hache-démon) : une arme de mêlée normale du jeu, plus
#  une seule chose : elle DÉVORE les ennemis qu'elle tue.
#
#  Chaque ennemi tué par CETTE hache (son coup, ou une explosion qu'elle a
#  provoquée) fait un tirage avec le vol de vie de l'arme : réussi = 1 âme
#  (2 avec l'objet qui double le vol de vie, comme le soin du jeu).
#  - Seuls les kills de cette hache comptent : chaque Berserker a sa propre
#    hache, les kills des autres joueurs ne la nourrissent pas.
#  - Pas de limite de rythme : un coup qui tue 5 ennemis fait 5 tirages.
#  - Pendant la rage (Soif de sang), la hache ne mange pas : c'est le
#    Berserker qui se nourrit (voir extensions/player.gd).
#  - Apaisée (stade 5), elle ne mange plus du tout.
#
#  Branché sur les 5 scènes ethbk_soulreaver_N.tscn (case Script du nœud
#  racine) à la place de melee_weapon.gd du jeu.
#  Godot : on_killed_something est appelée par le jeu quand une hitbox de
#  l'arme tue quelque chose ; « . » appelle la version du jeu d'abord (elle
#  fait avancer les bonus fantômes « tous les N kills »).
#
#  LA DÉVORATION : chaque ennemi qu'elle tue se dissout, et ses morceaux
#  (sang, braises) sont aspirés par la hache-démon
#  (content/devoration/ethbk_devoration.gd).
#
#  LE CYCLONE DE MORT (rage) : au lieu de frapper (balayage normal), la
#  hache-démon tourne à 360° autour du Berserker, sans arrêt :
#  - should_shoot() répond « non » : le jeu ne lance plus de coups ;
#  - sa zone de coups (hitbox) reste ACTIVE en permanence ;
#  - à chaque tour complet, on « oublie » qui a déjà été touché
#    (ignored_objects) : chaque ennemi peut être touché une fois par tour.
#    Un tour dure le temps de recharge de l'arme (borné) : les dégâts par
#    seconde restent proches de ceux d'une frappe normale. Ce temps de
#    recharge (current_stats.cooldown) inclut déjà la Vitesse d'attaque du
#    joueur : plus il frappe vite, plus le cyclone tourne vite.
#  - Poussée : celle de l'arme + ETHBK_POUSSEE_RAGE, vers l'extérieur.
#  - on dit au jeu qu'elle « frappe » (set_shooting) : la traînée de sang
#    se dessine toute seule, et la recharge est en pause.
#  Godot 3 : le _physics_process du jeu (weapon.gd) est appelé AVANT le nôtre
#  automatiquement (comme _ready) : on écrase donc sa position après lui.
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const ETHBK_DEVORATION = preload("res://mods-unpacked/Ethinil-Berserker/content/devoration/ethbk_devoration.gd")

# Distance minimale entre le centre du Berserker et le manche (px). Le vrai
# rayon dépend de la Portée : voir ethbk_rayon()
const ETHBK_RAYON_MIN = 24.0
# La zone de coups est étirée vers lui jusqu'à cette distance de son centre
# (px) : les ennemis collés à lui sont touchés aussi
const ETHBK_ZONE_INTERIEURE = 10.0
# Durée d'un tour, bornée (secondes). 0,25 s = 4 tours par seconde : au-delà
# on ne verrait plus qu'un disque flou
const ETHBK_TOUR_MIN = 0.25
const ETHBK_TOUR_MAX = 1.2
# Poussée en plus pendant le cyclone (la Poussée de l'arme + ce bonus)
const ETHBK_POUSSEE_RAGE = 5

var ethbk_orbite = false
var ethbk_angle = 0.0
var ethbk_tours = 0
var ethbk_position_avant = Vector2.ZERO
var ethbk_sprite_position_avant = Vector2.ZERO
var ethbk_sprite_rotation_avant = 0.0
var ethbk_zone = null             # la CollisionShape2D de la zone de coups
var ethbk_zone_forme_avant = null
var ethbk_zone_position_avant = Vector2.ZERO
var ethbk_rayon_actuel = ETHBK_RAYON_MIN
# Un ennemi qui reste DANS la zone de coups (collé au Berserker, au
# centre du tourbillon) n'est touché qu'une fois : le jeu ne frappe qu'à
# l'ENTRÉE dans la zone (le signal area_entered de la Hurtbox ennemie).
# Vider ignored_objects ne suffit pas. À chaque nouveau tour, on éteint
# donc la zone une image, puis on la rallume : les ennemis dedans y
# « entrent » à nouveau et sont frappés.
var ethbk_reactiver = false


func on_killed_something(thing_killed: Node, hitbox: Hitbox) -> void:
	.on_killed_something(thing_killed, hitbox)
	ethbk_devorer()
	ETHBK_DEVORATION.devorer(self, thing_killed)


func ethbk_devorer() -> void:
	var p = player_index
	if p < 0 or p >= RunData.get_player_count():
		return
	# 28/11 : la hache-démon garde le Vol de vie TOUT le temps, rage comprise :
	# les ennemis tués en rage donnent donc aussi des âmes
	# Apaisée (stade 5) : elle ne réclame plus d'âmes
	if ETHBK_EVOLUTION.etat(p).dernier:
		return
	# Même chance que le vol de vie du jeu (RunData.manage_life_steal) :
	# la stat de l'arme, qui inclut le vol de vie du joueur
	if randf() < current_stats.lifesteal:
		var ames = 1
		if RunData.get_player_effects(p).has(Keys.stat_double_lifesteal_bonus_hash) and RunData.get_player_effect_bool(Keys.stat_double_lifesteal_bonus_hash, p):
			ames = 2
		ETHBK_EVOLUTION.ajouter_ames(p, ames)


# ------------------------------------------------------- CYCLONE DE MORT ---

# Pendant la rage, le jeu ne lance plus de coups : c'est l'orbite qui frappe
func should_shoot() -> bool:
	if ethbk_orbite or ethbk_rage():
		return false
	return .should_shoot()


func ethbk_rage() -> bool:
	return ETHBK_COMMUN.est_berserker(player_index) and ETHBK_COMMUN.en_rage(self, player_index)


func _physics_process(delta: float) -> void:
	var rage = ethbk_rage()
	# On attend la fin du coup en cours (sinon son animation se battrait avec
	# l'orbite)
	if rage and not ethbk_orbite and not _is_shooting:
		ethbk_commencer_orbite()
	elif not rage and ethbk_orbite:
		ethbk_finir_orbite()
	if ethbk_orbite:
		ethbk_tourner(delta)


func ethbk_commencer_orbite() -> void:
	ethbk_orbite = true
	ethbk_position_avant = position
	ethbk_sprite_position_avant = sprite.position
	ethbk_sprite_rotation_avant = sprite.rotation
	sprite.rotation = 0.0
	ethbk_angle = (global_position - _parent.global_position).angle()
	ethbk_tours = 0
	ethbk_etirer_zone()
	ethbk_nouveau_tour()
	enable_hitbox()
	# « En train de frapper » pour le jeu : la recharge ne tourne pas, et la
	# traînée de sang (qui ne se dessine que pendant un coup) s'allume
	set_shooting(true)


func ethbk_finir_orbite() -> void:
	ethbk_orbite = false
	ethbk_reactiver = false
	disable_hitbox()
	set_shooting(false)
	if ethbk_zone != null and is_instance_valid(ethbk_zone):
		ethbk_zone.shape = ethbk_zone_forme_avant
		ethbk_zone.position = ethbk_zone_position_avant
	position = ethbk_position_avant
	sprite.position = ethbk_sprite_position_avant
	sprite.rotation = ethbk_sprite_rotation_avant


func ethbk_tourner(delta: float) -> void:
	if not is_instance_valid(_parent):
		return
	# La zone éteinte au début du tour (image précédente) se rallume
	if ethbk_reactiver:
		ethbk_reactiver = false
		_hitbox.enable()
	var duree_tour = clamp(current_stats.cooldown / 60.0, ETHBK_TOUR_MIN, ETHBK_TOUR_MAX)
	ethbk_angle += TAU / duree_tour * delta
	var tours = int(floor(ethbk_angle / TAU))
	if tours != ethbk_tours:
		ethbk_tours = tours
		ethbk_nouveau_tour()
	# La hache, manche vers lui, tête vers l'extérieur
	global_position = _parent.global_position + Vector2(cos(ethbk_angle), sin(ethbk_angle)) * ethbk_rayon_actuel
	global_rotation = ethbk_angle
	# Le recul pousse les ennemis vers l'extérieur du cyclone, avec un bonus
	# de Poussée (le même appel que update_knockback() du jeu, + le bonus)
	_hitbox.set_knockback(Vector2(cos(ethbk_angle), sin(ethbk_angle)), current_stats.knockback + ETHBK_POUSSEE_RAGE, current_stats.knockback_piercing)


# Un nouveau tour : nouvelle attaque (pour le jeu), les ennemis déjà
# touchés peuvent l'être à nouveau. (Le son : la boucle du tourbillon,
# content/rage/ethbk_tourbillon.gd)
func ethbk_nouveau_tour() -> void:
	_hitbox.ignored_objects.clear()
	_hitbox.disable()
	ethbk_reactiver = true
	if _shooting_behavior != null and _shooting_behavior.has_method("_get_next_attack_id"):
		_hitbox.player_attack_id = _shooting_behavior._get_next_attack_id()


# PORTÉE pendant le cyclone. La zone de coups (Hitbox / Collision, un
# rectangle) est placée dans l'image de la hache. Son bord extérieur, en
# partant du manche (l'origine de l'arme) :
#   position de l'image + position de la Hitbox + position du rectangle
#   + sa demi-largeur.
# On éloigne la hache pour que ce bord arrive pile à la Portée de l'arme
# (current_stats.max_range, qui inclut la stat Portée du joueur).
# L'image a une échelle (Sprite > Scale, 0,57 au T1 ... 0,9 au T5) : tout ce
# qui est DANS l'image (Hitbox, rectangle) est réduit d'autant.
func ethbk_bord_exterieur(zone: CollisionShape2D) -> float:
	var forme = zone.shape as RectangleShape2D
	var x = _hitbox.position.x + zone.position.x + (forme.extents.x if forme != null else 0.0)
	return sprite.position.x + x * sprite.scale.x


func ethbk_rayon(bord: float) -> float:
	return max(ETHBK_RAYON_MIN, current_stats.max_range - bord)


# En s'éloignant, la hache laisse un trou entre lui et elle : on allonge la
# zone de coups vers l'intérieur, jusqu'à ETHBK_ZONE_INTERIEURE px de son
# centre. On travaille sur une COPIE de la forme (duplicate) : la forme
# d'origine est partagée par toutes les haches du même stade (en coop,
# deux Berserker), il ne faut pas la modifier.
func ethbk_etirer_zone() -> void:
	ethbk_zone = _hitbox.get_node_or_null("Collision")
	if ethbk_zone == null or not (ethbk_zone.shape is RectangleShape2D):
		ethbk_zone = null
		ethbk_rayon_actuel = ETHBK_RAYON_MIN
		return
	ethbk_zone_forme_avant = ethbk_zone.shape
	ethbk_zone_position_avant = ethbk_zone.position
	var bord = ethbk_bord_exterieur(ethbk_zone)
	ethbk_rayon_actuel = ethbk_rayon(bord)
	# Bornes de la zone, depuis le manche : de (ZONE_INTERIEURE - rayon)
	# (presque au centre du Berserker) jusqu'au bord extérieur
	var interieur = ETHBK_ZONE_INTERIEURE - ethbk_rayon_actuel
	var forme = ethbk_zone_forme_avant.duplicate()
	# (on divise par l'échelle de l'image : la forme vit DANS l'image)
	forme.extents.x = (bord - interieur) / 2.0 / sprite.scale.x
	ethbk_zone.shape = forme
	# Le centre du rectangle, ramené dans les coordonnées de la Hitbox
	ethbk_zone.position.x = ((bord + interieur) / 2.0 - sprite.position.x) / sprite.scale.x - _hitbox.position.x
