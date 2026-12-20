extends "res://weapons/ranged/ranged_weapon.gd"

# =============================================================================
#  SPARKY, le flingue laser du pilote (et le canon du mecha).
#
#  Un RAYON CONTINU, inspiré des lasers des plantes mécas de Primal Dread
#  (projectiles/laser_enemy) et de la Foreuse :
#   - CIBLE : la plus proche du CENTRE DU JOUEUR (pas du canon), puis
#     VERROUILLÉE tant qu'elle est vivante et à portée ;
#   - côté DÉGÂTS : l'arme tire très souvent (recharge 12 = 5 fois par
#     seconde) un VRAI projectile du jeu, invisible (ethmc_rayon.gd). Sans
#     objet, il s'arrête sur le premier ennemi touché : mono-cible. Comme
#     c'est un vrai projectile, Perforation, Rebond, Cache-Oeil… marchent ;
#   - côté IMAGE : un faisceau en 3 couches (halo, corps, cœur) du canon au
#     bout du rayon. Le BOUT GLISSE en douceur d'une cible à l'autre (c'est
#     le même rayon qui se déplace), avec une lueur et des étincelles à
#     l'impact. Il s'allume en « jaillissant » du canon et s'éteint en fondu.
#     Sa taille (echelle_rayon) grandit avec les stades du mecha ;
#   - SURCHAUFFE : la recharge longue du jeu (comme le Chain Gun) : tous les
#     X tirs, une pause. Pendant la pause, le rayon s'éteint, le bout du
#     canon rougeoie, de la fumée s'en échappe, et le flingue vire au rouge.
#
#  Unity : un MonoBehaviour d'arme avec 3 LineRenderer, un point d'impact
#  qui fait un Vector3.Lerp vers la cible, et deux ParticleSystem.
# =============================================================================

const ETHMC_TEXTURE_RAYON = preload("res://projectiles/laser_enemy/laser_enemy.png")
const ETHMC_TEXTURE_CHALEUR = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/weapons/flingue_laser/ethmc_surchauffe.png")
const ETHMC_TEXTURE_FUMEE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/weapons/flingue_laser/ethmc_fumee.png")
const ETHMC_TAILLE_TEXTURE = 64.0

# ---- Réglables dans l'Inspecteur (nœud racine de la scène de l'arme) ----
export(Color) var couleur_rayon = Color(1.0, 0.35, 0.2, 1.0)
export(Color) var couleur_halo = Color(1.0, 0.25, 0.1, 0.35)
export(Color) var couleur_coeur = Color(1.0, 0.95, 0.75, 1.0)
# Épaisseur du corps du rayon à pied (1 = 64 px)
export(float, 0.02, 1.0) var epaisseur_rayon = 0.1
# Taille du rayon : 1 à pied, augmentée par le mecha à chaque stade
export(float, 0.5, 5.0) var echelle_rayon = 1.0
# Le rayon « vibre » un peu : 0 = rayon fixe
export(float, 0.0, 0.5) var vibration_rayon = 0.15
# --- Effets « rayon d'énergie » (de plus en plus forts avec les MK) ---
# Force selon le stade : Sparky, MK1, MK2, MK3, MK4 (0 = rien)
export(Array) var effets_par_stade = [0.0, 0.25, 0.5, 0.85, 1.0]
# Spirale : 2 filaments lumineux qui tournent autour du rayon
export(float, 0.0, 3.0) var spirale_amplitude = 1.1   # × l'épaisseur du rayon
export(float, 10.0, 200.0) var spirale_pas = 55.0     # px pour un tour
export(float, 0.0, 30.0) var spirale_vitesse = 9.0
# Ondes : des anneaux de lumière qui filent du canon vers la cible
export(int, 0, 8) var ondes_nombre = 3
export(float, 50.0, 3000.0) var ondes_vitesse = 900.0
# Vitesse à laquelle le bout du rayon glisse vers sa cible (plus grand = plus vif)
export(float, 1.0, 60.0) var vitesse_glissement = 30.0
# Vitesse d'allumage / d'extinction du rayon
export(float, 1.0, 30.0) var vitesse_fondu = 10.0
# Surchauffe
export(float, 0.1, 5.0) var taille_chaleur = 1.8
export(float, 0.0, 20.0) var pulsation_chaleur = 10.0
export(Color) var couleur_flingue_chaud = Color(1.0, 0.35, 0.3, 1.0)
export(int, 0, 60) var fumee_par_seconde = 14

# DÉCHARGE DE SURCHAUFFE : quand le canon surchauffe, il relâche sa chaleur
# en une onde de choc autour du joueur (une explosion du jeu, comme les
# Mines). Dégâts = dégâts d'une touche × decharge_degats ; taille de
# l'explosion = decharge_taille × la taille du rayon (plus grosse avec les MK).
export(bool) var decharge_active = true
export(float, 0.0, 20.0) var decharge_degats = 5.0
export(float, 0.1, 3.0) var decharge_taille = 0.9
# Teinte de l'explosion (chaleur) : rouge orangé, pour la distinguer des
# explosions classiques
export(Color) var decharge_couleur = Color(1.0, 0.45, 0.3, 1.0)
const ETHMC_EXPLOSION = preload("res://items/all/00_base_game/landmines/landmine_exploding_effect.tres")
var _ethmc_etait_en_surchauffe: = false

# ALARME de surchauffe : « bip… bip… bip… » tant que le canon refroidit
export(bool) var alarme_active = true
export(float, 0.1, 1.0) var alarme_ecart = 0.3        # secondes entre deux bips
export(float, -40.0, 10.0) var alarme_volume = -8.0   # en décibels
const ETHMC_SON_ALARME = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/weapons/flingue_laser/ethmc_alarme.wav")
var _ethmc_prochain_bip: = 0.0
var _ethmc_args_decharge: = WeaponServiceExplodeArgs.new()

var _ethmc_halo: Line2D
var _ethmc_corps: Line2D
var _ethmc_coeur_rayon: Line2D
var _ethmc_impact: Sprite
var _ethmc_etincelles: CPUParticles2D
var _ethmc_chaleur: Sprite
var _ethmc_coeur: Sprite
var _ethmc_fumee: CPUParticles2D
var _ethmc_additif: CanvasItemMaterial

var _ethmc_depuis_tir: = 99.0
var _ethmc_dernier_point = null   # Vector2 : dernier endroit visé (ou null)
var _ethmc_age_point: = 99.0      # secondes depuis qu'on a vu un ennemi VIVANT à viser
var _ethmc_intensite: = 0.0      # 0 = éteint, 1 = allumé (pour le fondu)
var _ethmc_bout: = Vector2.ZERO   # bout du rayon (position dans le monde)
var _ethmc_muzzle_origine = null
var _ethmc_verrou = null
var _ethmc_dernier_projectile = null
var _ethmc_touches: = []
# Éclairs de Rebond / Perforation : un petit trait qui s'efface, du coup
# précédent au coup suivant d'un même projectile. Sans eux, un ennemi tué
# par un rebond mourait sans qu'aucun rayon ne le touche à l'écran.
var _ethmc_coups_precedents: = {}   # id du projectile -> Vector2
var _ethmc_eclairs: = []            # [Line2D, temps restant]
var _ethmc_spirales: = []           # 2 Line2D
var _ethmc_ondes: = []              # Sprites
var _ethmc_force_effets: = 0.0
const ETHMC_DUREE_ECLAIR = 0.18
const ETHMC_ECLAIR_DELAI_MAX = 300        # ms entre deux coups d'un même projectile
const ETHMC_ECLAIR_LONGUEUR_MAX = 600.0   # px


func _ready() -> void:
	# (Godot 3 appelle tout seul le _ready() des scripts parents avant celui-ci)
	_ethmc_additif = CanvasItemMaterial.new()
	_ethmc_additif.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Le faisceau : 3 lignes superposées, « toplevel » (points dans le monde)
	#  - halo : large, transparent, additif (la lumière autour)
	#  - corps : la texture du laser ennemi (bords sombres, centre clair)
	#  - cœur : fin, presque blanc, additif (le centre brûlant)
	_ethmc_halo = _ethmc_nouvelle_ligne(couleur_halo, null, true, 1)
	_ethmc_corps = _ethmc_nouvelle_ligne(couleur_rayon, ETHMC_TEXTURE_RAYON, false, 2)
	_ethmc_coeur_rayon = _ethmc_nouvelle_ligne(couleur_coeur, null, true, 3)
	# Spirale (2 brins décalés d'un demi-tour) et ondes
	for _i in 2:
		_ethmc_spirales.append(_ethmc_nouvelle_ligne(couleur_coeur, null, true, 3))
	for _i in 8:
		_ethmc_ondes.append(_ethmc_nouveau_rond(couleur_coeur))
	# Le rayon s'évase un peu vers la cible (moins « tige » qu'une ligne
	# de même épaisseur partout)
	var evase = Curve.new()
	evase.add_point(Vector2(0.0, 0.55))
	evase.add_point(Vector2(0.15, 0.85))
	evase.add_point(Vector2(1.0, 1.0))
	for ligne in [_ethmc_halo, _ethmc_corps]:
		ligne.width_curve = evase

	# Lueur et étincelles au point d'impact
	# (couleurs tirées de celles du rayon : un drone bleu fait des étincelles bleues)
	_ethmc_impact = _ethmc_nouveau_rond(couleur_rayon.lightened(0.3))
	var fin_etincelles = couleur_rayon
	fin_etincelles.a = 0.0
	_ethmc_etincelles = _ethmc_nouvelles_particules(
		couleur_coeur, fin_etincelles, 30, 0.35, 180.0, 160.0, 0.25)

	# Surchauffe : grand halo rouge + petit cœur clair, et fumée
	_ethmc_chaleur = _ethmc_nouveau_rond(Color(1, 1, 1, 1))
	_ethmc_coeur = _ethmc_nouveau_rond(Color(1, 0.9, 0.5, 1))
	_ethmc_fumee = _ethmc_nouvelles_particules(
		Color(0.55, 0.55, 0.55, 0.8), Color(0.35, 0.35, 0.35, 0.0), max(1, fumee_par_seconde), 1.0, 25.0, 40.0, 0.6)
	_ethmc_fumee.direction = Vector2(0, -1)
	_ethmc_fumee.gravity = Vector2(0, -30)
	_ethmc_fumee.material = null


func _ethmc_nouvelle_ligne(couleur: Color, texture: Texture, additive: bool, z: int) -> Line2D:
	var ligne = Line2D.new()
	ligne.set_as_toplevel(true)
	ligne.default_color = couleur
	if texture != null:
		ligne.texture = texture
		ligne.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	if additive:
		ligne.material = _ethmc_additif
	ligne.joint_mode = Line2D.LINE_JOINT_ROUND
	ligne.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ligne.end_cap_mode = Line2D.LINE_CAP_ROUND
	ligne.z_index = z
	ligne.visible = false
	add_child(ligne)
	return ligne


func _ethmc_nouveau_rond(couleur: Color) -> Sprite:
	var rond = Sprite.new()
	rond.set_as_toplevel(true)
	rond.texture = ETHMC_TEXTURE_CHALEUR
	rond.material = _ethmc_additif
	rond.modulate = couleur
	rond.z_index = 3
	rond.visible = false
	add_child(rond)
	return rond


func _ethmc_nouvelles_particules(debut: Color, fin: Color, nombre: int, duree: float, ecart: float, vitesse: float, taille: float) -> CPUParticles2D:
	var p = CPUParticles2D.new()
	p.set_as_toplevel(true)
	p.texture = ETHMC_TEXTURE_FUMEE
	p.material = _ethmc_additif
	p.z_index = 3
	p.emitting = false
	p.amount = nombre
	p.lifetime = duree
	p.spread = ecart
	p.gravity = Vector2.ZERO
	p.initial_velocity = vitesse
	p.initial_velocity_random = 0.5
	p.scale_amount = taille
	p.scale_amount_random = 0.5
	var degrade = Gradient.new()
	degrade.set_color(0, debut)
	degrade.set_color(1, fin)
	p.color_ramp = degrade
	add_child(p)
	return p


# Appelée par le mecha à chaque stade : le rayon grandit et grossit
func ethmc_regler_echelle(valeur: float, stade: int = -1) -> void:
	echelle_rayon = valeur
	if stade >= 0 and effets_par_stade.size() > 0:
		_ethmc_force_effets = float(effets_par_stade[int(min(stade, effets_par_stade.size() - 1))])


# -----------------------------------------------------------------------------
#  CIBLE : la plus proche du CENTRE du joueur, puis verrouillée.
#  Le jeu appelle cette fonction pour choisir sa cible ; sa version mesure
#  depuis l'arme (le canon). _targets_in_range = ennemis à portée (le jeu la
#  tient à jour).
# -----------------------------------------------------------------------------
func get_direction_and_calculate_target() -> float:
	# On garde la cible verrouillée pour l'ACHEVER, mais seulement tant qu'on
	# peut lui TIRER dessus. La zone de détection du jeu est plus grande que
	# la portée de tir : une cible qui s'éloignait restait verrouillée (encore
	# « détectée ») alors qu'on ne pouvait plus la toucher, et l'arme
	# attendait sans tirer. Hors de portée de tir = on change de cible.
	if _ethmc_vivant(_ethmc_verrou) and global_position.distance_to(_ethmc_verrou.global_position) > get_max_range():
		_ethmc_verrou = null
	if not (_ethmc_vivant(_ethmc_verrou) and _targets_in_range.has(_ethmc_verrou)):
		_ethmc_verrou = null
		if _targets_in_range.size() > 0:
			var centre = _parent.global_position if is_instance_valid(_parent) else global_position
			var plus_proche = Utils.get_nearest_no_max(_targets_in_range, centre, current_stats.min_range)
			# (la plus proche peut elle-même être hors de portée de tir : on
			# ne la verrouille pas, on réessaiera à l'image suivante)
			if plus_proche[0] != null and global_position.distance_to(plus_proche[0].global_position) <= get_max_range():
				_ethmc_verrou = plus_proche[0]
	if _ethmc_verrou == null:
		_current_target = []   # pas de vieille cible gardée par le jeu
		return rotation if _is_shooting else _current_idle_angle
	_current_target = [_ethmc_verrou, global_position.distance_to(_ethmc_verrou.global_position)]
	return (Utils.get_target_position(_ethmc_verrou, global_position) - global_position).angle()


# Distance (en pixels) sous laquelle on considère que le rayon est ARRIVÉ
# sur sa cible
const ETHMC_ARRIVEE = 24.0


# Nombre d'essais sautés D'AFFILÉE au maximum (voir shoot) : un essai par
# image, donc 20 = environ 1/3 de seconde. Au-delà, on tire quand même :
# un rayon qui n'arrive pas à « rattraper » sa cible ne doit jamais
# retarder l'arme longtemps.
const ETHMC_SAUTS_MAX = 20
var _ethmc_sauts: = 0


func shoot() -> void:
	# Le rayon glisse vers sa nouvelle cible : tant qu'il n'y est pas
	# arrivé, on ne fait PAS de dégâts (sinon la cible prend des coups avant
	# que le rayon ne la touche à l'écran). On garde le rayon allumé.
	var cible = _ethmc_cible()
	if _ethmc_intensite > 0.01 and _ethmc_vivant(cible):
		var vise = ethmc_point_vise(cible, muzzle.global_position)
		if _ethmc_bout.distance_to(vise) > ETHMC_ARRIVEE * echelle_rayon:
			if _ethmc_sauts < ETHMC_SAUTS_MAX:
				_ethmc_sauts += 1
				_ethmc_depuis_tir = 0.0
				# BUG du 11/12 (l'arme ne tirait plus du tout) : avant
				# d'appeler shoot(), le jeu met _is_shooting à true, et c'est
				# le tir du jeu (.shoot) qui le remet à false à la fin. En
				# sautant le tir, on le laissait à true POUR TOUJOURS : l'arme
				# croyait être encore en train de tirer et ne tirait plus.
				# On le remet donc à false nous-mêmes : le jeu réessaiera à
				# l'image suivante.
				set_shooting(false)
				return
			# Trop de tirs sautés : on pose le rayon sur la cible et on tire.
			_ethmc_bout = vise
	_ethmc_sauts = 0
	# Le tir normal du jeu (il crée notre projectile invisible)
	.shoot()
	_ethmc_depuis_tir = 0.0


# Appelée par le jeu (RangedWeapon) pour chaque projectile tiré : on écoute
# qui il touche (Perforation, Rebond).
func on_projectile_shot(projectile: Node2D) -> void:
	.on_projectile_shot(projectile)
	if not is_instance_valid(projectile):
		return
	_ethmc_dernier_projectile = projectile
	_ethmc_touches = []
	# Les projectiles sont recyclés par le jeu (pool) : on oublie l'ancien
	# trajet de celui-ci
	var _e = _ethmc_coups_precedents.erase(projectile.get_instance_id())
	if not projectile.is_connected("hit_something", self, "_ethmc_on_touche"):
		projectile.connect("hit_something", self, "_ethmc_on_touche", [projectile])


func _ethmc_on_touche(chose_touchee: Node, _degats: int, projectile) -> void:
	if projectile == _ethmc_dernier_projectile:
		_ethmc_touches.append(chose_touchee)
	if not is_instance_valid(chose_touchee) or not is_instance_valid(projectile):
		return
	# Position du coup, prise MAINTENANT (l'ennemi peut mourir juste après)
	var ici = ethmc_centre(chose_touchee)
	var maintenant = OS.get_ticks_msec()
	var id = projectile.get_instance_id()
	if _ethmc_coups_precedents.has(id):
		var avant = _ethmc_coups_precedents[id]
		# Seulement un VRAI rebond/perçage : coup suivant rapide et proche.
		# Sinon (projectile recyclé, ou parti très loin tout droit) on ne
		# relie pas : ça donnait des traits à travers tout l'écran.
		if (maintenant - avant[1] <= ETHMC_ECLAIR_DELAI_MAX
				and avant[0].distance_to(ici) <= ETHMC_ECLAIR_LONGUEUR_MAX):
			_ethmc_nouvel_eclair(avant[0], ici)
	_ethmc_coups_precedents[id] = [ici, maintenant]


func _ethmc_nouvel_eclair(de: Vector2, a: Vector2) -> void:
	var ligne = _ethmc_nouvelle_ligne(couleur_rayon, ETHMC_TEXTURE_RAYON, false, 2)
	ligne.points = PoolVector2Array([de, a])
	ligne.width = ETHMC_TAILLE_TEXTURE * epaisseur_rayon * echelle_rayon * 0.7
	ligne.visible = true
	_ethmc_eclairs.append([ligne, ETHMC_DUREE_ECLAIR])


func _ethmc_maj_eclairs(delta: float) -> void:
	for i in range(_ethmc_eclairs.size() - 1, -1, -1):
		var e = _ethmc_eclairs[i]
		e[1] -= delta
		if e[1] <= 0.0 or not is_instance_valid(e[0]):
			if is_instance_valid(e[0]):
				e[0].queue_free()
			_ethmc_eclairs.remove(i)
		else:
			e[0].modulate.a = e[1] / ETHMC_DUREE_ECLAIR


# GARDE-FOU (bug rare du 11/12 : après une surchauffe, l'arme ne
# retirait plus). Le jeu met _is_shooting à true pendant un tir et c'est le
# tir lui-même qui le remet à false à la fin de son petit recul animé (une
# « tween » qu'il attend). Si cette animation ne se termine jamais, l'arme
# croit tirer pour toujours. Un tir dure ~0,1 s : au-delà de 0,6 s, on
# débloque nous-mêmes.
var _ethmc_temps_tir: = 0.0
const ETHMC_TIR_MAX = 0.6


func _ethmc_garde_fou(delta: float) -> void:
	if not _is_shooting:
		_ethmc_temps_tir = 0.0
		return
	_ethmc_temps_tir += delta
	if _ethmc_temps_tir > ETHMC_TIR_MAX:
		_ethmc_temps_tir = 0.0
		set_shooting(false)


# MORT DU JOUEUR (coop : la partie continue sans lui). Le jeu appelle
# disable_hitbox() sur ses armes, puis cache et arrête le conteneur des
# armes (Utils.disable_node). Mais nos effets sont « toplevel »
# (set_as_toplevel, pour être placés en coordonnées du monde) : un nœud
# toplevel n'hérite PAS de la visibilité de son parent, et notre _process
# est arrêté. Les étincelles et la fumée restaient donc là où il est mort.
# On éteint et on cache tout nous-mêmes.
func disable_hitbox() -> void:
	.disable_hitbox()
	if _parent != null and is_instance_valid(_parent) and "dead" in _parent and _parent.dead:
		ethmc_eteindre_effets()


func ethmc_eteindre_effets() -> void:
	for p in [_ethmc_etincelles, _ethmc_fumee]:
		if p != null and is_instance_valid(p):
			p.emitting = false
			p.visible = false
	var noeuds = [_ethmc_halo, _ethmc_corps, _ethmc_coeur_rayon, _ethmc_impact, _ethmc_chaleur, _ethmc_coeur]
	noeuds += _ethmc_spirales + _ethmc_ondes
	for e in _ethmc_eclairs:
		noeuds.append(e[0])
	for n in noeuds:
		if n != null and is_instance_valid(n):
			n.visible = false


func _process(delta: float) -> void:
	_ethmc_garde_fou(delta)
	_ethmc_maj_rayon(delta)
	_ethmc_maj_eclairs(delta)
	_ethmc_maj_chaleur()


# Temps (s) pendant lequel le rayon reste sur l'endroit où sa cible est
# morte, avant de s'éteindre. Et marge (px) au-delà de la portée.
const ETHMC_SUIVI_MORT = 0.12
const ETHMC_MARGE_PORTEE = 60.0


func _ethmc_maj_rayon(delta: float) -> void:
	_ethmc_depuis_tir += delta
	var depart = muzzle.global_position
	var cible = _ethmc_cible()
	var a_une_cible = _ethmc_vivant(cible)

	# Allumé tant que les tirs s'enchaînent (current_stats.cooldown est déjà
	# corrigé par la Vitesse d'attaque). Quand la cible meurt, le jeu en
	# choisit une autre et retire aussitôt : le rayon RESTE allumé et son
	# bout glisse vers la nouvelle cible. Il ne s'éteint que si plus rien
	# n'est tiré (plus d'ennemi à portée, ou surchauffe).
	var ecart_tirs = current_stats.cooldown / 60.0 + 0.15
	var allume = _ethmc_depuis_tir < ecart_tirs

	# Le bout va sur la CIBLE verrouillée (le projectile apparaît sur elle,
	# c'est donc elle qui prend les coups). On retient où elle était : si
	# elle meurt (souvent dès le 1er tir), le rayon finit quand même son
	# trajet jusqu'à l'endroit où elle est morte.
	_ethmc_age_point += delta
	var vise_noeud = cible if a_une_cible else _ethmc_premier_touche()
	if vise_noeud != null:
		_ethmc_dernier_point = ethmc_point_vise(vise_noeud, depart)
		_ethmc_age_point = 0.0
	# BUG du 18/12 (rayons « dans le sol » ou « très loin sans raison », surtout
	# avec 6 drones qui se volent les kills) : l'ancien code gardait le rayon
	# allumé ~0,35 s après la mort de la cible, pointé sur son cadavre ; et
	# le dernier point n'était JAMAIS oublié, donc au rallumage le rayon
	# pouvait partir vers un vieil endroit à l'autre bout de l'écran.
	#  - plus rien de VIVANT à viser depuis un instant : on éteint (fondu) ;
	#  - un point trop loin du canon (au-delà de la portée) n'est jamais visé.
	if _ethmc_age_point > ETHMC_SUIVI_MORT:
		allume = false
	if _ethmc_dernier_point != null and depart.distance_to(_ethmc_dernier_point) > get_max_range() + ETHMC_MARGE_PORTEE:
		_ethmc_dernier_point = null
		allume = false

	# Fondu : l'intensité monte ou descend en douceur
	var visee = 1.0 if allume else 0.0
	var etait_eteint = _ethmc_intensite <= 0.01
	_ethmc_intensite = move_toward(_ethmc_intensite, visee, delta * vitesse_fondu)
	# Complètement éteint : on OUBLIE l'ancien point et les anciens touchés
	if _ethmc_intensite <= 0.01 and not allume:
		_ethmc_dernier_point = null
		_ethmc_touches = []

	# À l'ALLUMAGE, le bout est posé DIRECTEMENT sur la cible : le 1er tir
	# touche tout de suite, le rayon doit déjà y être. Ensuite il GLISSE
	# d'une cible à l'autre (et ne fait pas de dégâts avant d'arriver :
	# voir shoot()).
	if etait_eteint:
		_ethmc_bout = _ethmc_dernier_point if _ethmc_dernier_point != null else depart
	elif _ethmc_dernier_point != null:
		_ethmc_bout = _ethmc_bout.linear_interpolate(_ethmc_dernier_point, min(1.0, delta * vitesse_glissement))

	var visible_maintenant = _ethmc_intensite > 0.01
	for objet in [_ethmc_halo, _ethmc_corps, _ethmc_coeur_rayon, _ethmc_impact]:
		objet.visible = visible_maintenant
	for objet in _ethmc_spirales + _ethmc_ondes:
		objet.visible = false
	_ethmc_etincelles.emitting = visible_maintenant and allume
	_ethmc_etincelles.global_position = _ethmc_bout
	if not visible_maintenant:
		return

	# Les points : canon, bout, puis les autres ennemis touchés en plus
	var points = PoolVector2Array([depart, _ethmc_bout])
	# (le premier est déjà le bout : on ajoute les SUIVANTS seulement, qui
	# n'existent qu'avec Perforation ou Rebond)
	var deja_premier = false
	for ennemi in _ethmc_touches:
		if not _ethmc_vivant(ennemi):
			continue
		if not deja_premier:
			deja_premier = true
			continue
		points.append(ethmc_centre(ennemi))

	var vibre = 1.0 - vibration_rayon + vibration_rayon * sin(OS.get_ticks_msec() * 0.03)
	var largeur = ETHMC_TAILLE_TEXTURE * epaisseur_rayon * echelle_rayon * vibre * _ethmc_intensite
	_ethmc_halo.points = points
	_ethmc_halo.width = largeur * 2.2
	_ethmc_corps.points = points
	_ethmc_corps.width = largeur
	_ethmc_coeur_rayon.points = points
	_ethmc_coeur_rayon.width = largeur * 0.3
	for ligne in [_ethmc_halo, _ethmc_corps, _ethmc_coeur_rayon]:
		ligne.modulate.a = _ethmc_intensite

	_ethmc_impact.global_position = _ethmc_bout
	_ethmc_impact.modulate.a = _ethmc_intensite * (0.7 + 0.3 * sin(OS.get_ticks_msec() * 0.02))
	_ethmc_impact.scale = Vector2.ONE * 0.4 * echelle_rayon * vibre
	_ethmc_etincelles.scale_amount = 0.25 * echelle_rayon
	_ethmc_effets_energie(depart, _ethmc_bout, largeur)


# Spirale + ondes sur le trait principal (canon → cible). Leur force dépend
# du MK (effets_par_stade) : rien sur Sparky, discret au MK1, plein au MK4.
func _ethmc_effets_energie(de: Vector2, a: Vector2, largeur: float) -> void:
	var force = _ethmc_force_effets
	var longueur = de.distance_to(a)
	if force <= 0.01 or longueur < 10.0:
		return
	var dir = (a - de) / longueur
	var perp = Vector2(-dir.y, dir.x)
	var t = OS.get_ticks_msec() * 0.001
	var amplitude = largeur * spirale_amplitude * force
	var nb = int(clamp(longueur / 6.0, 8, 160))
	for brin in 2:
		var ligne: Line2D = _ethmc_spirales[brin]
		var pts = PoolVector2Array()
		for i in nb + 1:
			var f = float(i) / nb
			var d = f * longueur
			# Phase : avance le long du rayon et tourne avec le temps ;
			# le 2e brin est décalé d'un demi-tour. Aux deux bouts,
			# l'amplitude retombe à 0 (la spirale « sort » du canon).
			var phase = TAU * d / spirale_pas - t * spirale_vitesse + brin * PI
			var bout = clamp(min(f, 1.0 - f) * 6.0, 0.0, 1.0)
			pts.append(de + dir * d + perp * sin(phase) * amplitude * bout)
		ligne.points = pts
		ligne.width = max(1.5, largeur * 0.18)
		ligne.modulate.a = _ethmc_intensite * (0.5 + 0.5 * force)
		ligne.visible = true
	# Ondes : n anneaux régulièrement espacés qui filent vers la cible
	var n = int(round(ondes_nombre * min(1.0, force * 1.5)))
	for i in _ethmc_ondes.size():
		var onde: Sprite = _ethmc_ondes[i]
		if i >= n:
			onde.visible = false
			continue
		var f = fmod(t * ondes_vitesse / max(longueur, 1.0) + float(i) / max(n, 1), 1.0)
		onde.global_position = de.linear_interpolate(a, f)
		onde.rotation = dir.angle()
		# Un anneau aplati (vu de profil) qui grossit puis s'éteint
		onde.scale = Vector2(0.12, 0.35 + 0.25 * f) * echelle_rayon * (0.6 + 0.4 * force)
		onde.modulate.a = _ethmc_intensite * force * (1.0 - f) * 0.9
		onde.visible = true


func _ethmc_maj_chaleur() -> void:
	# Surchauffe = la recharge longue est en cours (fonction du jeu)
	# (pas au début de la vague : le compteur de tirs vaut alors 0, et comme
	# 0 % n == 0, le jeu croit qu'on est en surchauffe pendant la toute
	# première attente → bips, fumée et rond rouge à tort)
	var en_surchauffe = is_big_reload_active() and _current_cooldown > 0 and _nb_shots_taken > 0
	# Début d'une surchauffe
	if en_surchauffe and not _ethmc_etait_en_surchauffe:
		_ethmc_decharge()
	_ethmc_etait_en_surchauffe = en_surchauffe
	# L'alarme : un bip toutes les « alarme_ecart » secondes
	if en_surchauffe and alarme_active:
		_ethmc_prochain_bip -= get_process_delta_time()
		if _ethmc_prochain_bip <= 0.0:
			_ethmc_prochain_bip = alarme_ecart
			SoundManager.play(ETHMC_SON_ALARME, alarme_volume, 0.0, true)
	else:
		_ethmc_prochain_bip = 0.0
	var reste = 0.0
	if en_surchauffe:
		# 1 au début de la pause, 0 à la fin : tout s'éteint doucement
		var duree_pause = max(1.0, current_stats.cooldown * current_stats.additional_cooldown_multiplier)
		reste = clamp(_current_cooldown / duree_pause, 0.0, 1.0)

	var bout = muzzle.global_position
	for rond in [_ethmc_chaleur, _ethmc_coeur]:
		rond.visible = en_surchauffe
		rond.global_position = bout
	_ethmc_fumee.global_position = bout
	_ethmc_fumee.emitting = en_surchauffe and fumee_par_seconde > 0

	# Le flingue (à pied) vire au rouge, puis revient à sa couleur
	sprite.modulate = Color(1, 1, 1, 1).linear_interpolate(couleur_flingue_chaud, reste)

	if not en_surchauffe:
		return
	var clignote = 0.75 + 0.25 * sin(OS.get_ticks_msec() * 0.001 * pulsation_chaleur)
	var taille = taille_chaleur * sqrt(echelle_rayon)
	_ethmc_chaleur.modulate.a = (0.4 + 0.6 * reste) * clignote
	_ethmc_chaleur.scale = Vector2.ONE * taille * (0.6 + 0.4 * reste)
	_ethmc_coeur.modulate.a = reste * clignote
	_ethmc_coeur.scale = Vector2.ONE * taille * 0.4


# Appelée par le mecha (ethmc_mecha_noeud.gd). En mecha, le flingue est
# CACHÉ (le canon est dessiné sur le MK) et le bout du canon (Muzzle) est
# ramené au centre de l'arme, que le mecha pose sur le canon dessiné.
# (« visible » et pas self_modulate : le jeu remet self_modulate à 1 à
# chaque coup critique, ça le faisait réapparaître.)
# L'onde de choc : on demande au jeu une explosion (WeaponService.explode),
# avec les stats de l'arme (critiques, bonus des stats…) et des dégâts
# multipliés. Elle part du joueur, pas du canon.
func _ethmc_decharge() -> void:
	if not decharge_active or not is_instance_valid(_parent):
		return
	var effet = ETHMC_EXPLOSION.duplicate()
	effet.scale = decharge_taille * (1.0 + echelle_rayon)
	var args = _ethmc_args_decharge
	args.pos = _parent.global_position
	# Les dégâts de l'arme comptent déjà % Dégâts et les bonus des stats ;
	# on ajoute le bonus « % Dégâts d'explosion » des objets (comme le jeu
	# le fait pour une arme qui explose). La TAILLE d'explosion des objets,
	# elle, est appliquée par le jeu lui-même (player_explosion.set_area).
	var bonus_explosion = Utils.get_stat(Keys.explosion_damage_hash, player_index) / 100.0
	args.damage = int(max(1, round(current_stats.damage * decharge_degats * (1.0 + bonus_explosion))))
	args.accuracy = current_stats.accuracy
	args.crit_chance = current_stats.crit_chance
	args.crit_damage = current_stats.crit_damage
	args.burning_data = current_stats.get("burning_data")
	args.scaling_stats = current_stats.scaling_stats
	args.from_player_index = player_index
	args.is_healing = false
	args.ignored_objects = []
	args.damage_tracking_key_hash = damage_tracking_key_hash
	args.from = null
	var explosion = WeaponService.explode(effet, args)
	_ethmc_teinter(explosion)


# Teinte l'explosion en rouge. ATTENTION : le jeu RECYCLE ses explosions
# (une « réserve », ou pool : une explosion finie est rangée puis réutilisée
# par la suivante, Mines comprises). Il faut donc lui rendre sa couleur
# normale à la fin, sinon la prochaine Mine exploserait en rouge.
# CONNECT_ONESHOT : la connexion se défait toute seule après un appel.
func _ethmc_teinter(explosion) -> void:
	if explosion == null or not is_instance_valid(explosion):
		return
	explosion.modulate = decharge_couleur
	var animation = explosion.get_node_or_null("%AnimationPlayer")
	if animation != null and not animation.is_connected("animation_finished", self, "_ethmc_detinter"):
		animation.connect("animation_finished", self, "_ethmc_detinter", [explosion], CONNECT_ONESHOT)


func _ethmc_detinter(_nom_animation: String, explosion) -> void:
	if is_instance_valid(explosion):
		explosion.modulate = Color.white


func ethmc_mode_mecha(actif: bool) -> void:
	if _ethmc_muzzle_origine == null:
		_ethmc_muzzle_origine = muzzle.position
	sprite.visible = not actif
	muzzle.position = -sprite.position if actif else _ethmc_muzzle_origine


# Le premier ennemi (encore vivant) touché par le dernier tir, ou null
func _ethmc_premier_touche():
	for ennemi in _ethmc_touches:
		if _ethmc_vivant(ennemi):
			return ennemi
	return null


# La cible que l'arme vise en ce moment (null s'il n'y en a pas).
# _current_target est rempli par le jeu : [ennemi, distance]
func _ethmc_cible() -> Node2D:
	if _current_target.size() > 0 and is_instance_valid(_current_target[0]):
		return _current_target[0]
	return null


# Le CENTRE du corps d'un ennemi. Dans Brotato, la position d'un ennemi
# (global_position) est à ses PIEDS ; son corps est plus haut. Sa zone de
# coups (Hurtbox) est, elle, centrée sur le corps : on prend son centre.
func ethmc_centre(ennemi) -> Vector2:
	var zone = ennemi.get("_hurtbox")
	if zone != null and is_instance_valid(zone):
		for enfant in zone.get_children():
			if enfant is CollisionShape2D:
				return enfant.global_position
		return zone.global_position
	return ennemi.global_position


# Où s'arrête le rayon : un peu AVANT le centre de l'ennemi, côté canon
# (à mi-chemin entre le centre et le bord de sa zone de coups). Le rayon
# entre dans le corps sans jamais ressortir derrière.
func ethmc_point_vise(ennemi, depuis: Vector2) -> Vector2:
	var centre = ethmc_centre(ennemi)
	var rayon = 0.0
	var zone = ennemi.get("_hurtbox")
	if zone != null and is_instance_valid(zone):
		for enfant in zone.get_children():
			if enfant is CollisionShape2D and enfant.shape is CircleShape2D:
				rayon = enfant.shape.radius * enfant.global_scale.x
			elif enfant is CollisionShape2D and enfant.shape is RectangleShape2D:
				rayon = min(enfant.shape.extents.x, enfant.shape.extents.y) * enfant.global_scale.x
	var vers_canon = depuis - centre
	if vers_canon.length() < 1.0:
		return centre
	return centre + vers_canon.normalized() * min(rayon * 0.5, vers_canon.length() * 0.5)


# Un ennemi encore là ET pas en train de mourir (« dead » passe à true dès
# sa mort, avant que son corps ne disparaisse)
func _ethmc_vivant(ennemi) -> bool:
	return ennemi != null and is_instance_valid(ennemi) and not ("dead" in ennemi and ennemi.dead)
