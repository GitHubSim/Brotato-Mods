extends Node2D

# =============================================================================
#  Le partenaire qui vient sauver le joueur (Montre-cœur).
#
#  Ce n'est pas un vrai joueur : pas de PV, il ne prend pas de coups et ne
#  ramasse rien. Mais il combat VRAIMENT : ses tirs sont de vrais projectiles
#  du joueur, créés avec les stats d'une arme T4 calculées sur les stats du
#  joueur qu'il protège (dégâts, critique, vitesse d'attaque…), et c'est ce
#  joueur qui est crédité des dégâts et des kills.
#
#  Déroulé : jingle → il tombe du haut de l'écran et se pose à côté du joueur
#  (gerbe d'étincelles) → il tire avec SIX armes pendant 5 s, chacune sur
#  une cible différente → il repart en sautant vers le haut et disparaît.
#
#  Les 6 armes sont placées comme celles d'un vrai joueur qui en a 6 (mêmes
#  points d'accroche que player.tscn, nœud Weapons/Six) et chacune a sa
#  propre cadence, décalée pour que les tirs s'enchaînent en rafale.
#
#  Son apparence est construite à partir de la fiche du personnage : le corps
#  de la patate + tous ses calques (Item Appearances), triés par profondeur.
# =============================================================================

const TEX_CORPS = preload("res://entities/units/player/potato.png")
const EthmgEffetTransformation = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/effects/mg_effet_transformation.gd")
const TEX_ETINCELLE = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/transformation/mg_etincelle.png")
const ECART = 120.0        # distance au joueur, en pixels
const MARGE_ECRAN = 90.0   # on reste au moins à X px du bord de l'écran
const DUREE_ARRIVEE = 0.45
const DUREE_DEPART = 0.5
# Points d'accroche des 6 armes d'un joueur (player.tscn, Weapons/Six)
const ACCROCHES = [Vector2(35, 45), Vector2(-35, 45), Vector2(-60, 0),
		Vector2(60, 0), Vector2(-35, -45), Vector2(35, -45)]
const LONGUEUR_DEVANT = 60.0   # du centre de l'image au bout de l'arme (départ du tir)

var _joueur = null
var _player_index: int = 0
var _fiche = null
var _stats = null
var _image_arme: Texture = null
var _couleur = null          # teinte des projectiles (frisbee) ou null
var _jingle: AudioStream = null
var _duree: float = 5.0
var _decalage: float = 15.0   # position de l'image de l'arme (main sur le point d'accroche)

var _corps: Node2D
var _armes: Array = []       # 6 pivots (Node2D) qui tournent pour viser
var _cadences: Array = []    # 6 minuteurs, un par arme
var _tween: Tween
var _args_tir = WeaponServiceSpawnProjectileArgs.new()
var _cote: float = 1.0


func init(joueur, player_index: int, fiche, stats, image_arme, couleur, jingle, duree: float, decalage: float = 15.0) -> void:
	_decalage = decalage
	_joueur = joueur
	_player_index = player_index
	_fiche = fiche
	_stats = stats
	_image_arme = image_arme
	_couleur = couleur
	_jingle = jingle
	_duree = duree


func _ready() -> void:
	z_index = 5
	_construire_apparence()
	_tween = Tween.new()
	add_child(_tween)
	for i in ACCROCHES.size():
		var minuteur = Timer.new()
		add_child(minuteur)
		# bind(i) : quand ce minuteur sonne, _tirer reçoit le numéro de SON arme
		minuteur.connect("timeout", self, "_tirer", [i])
		_cadences.append(minuteur)

	var arrivee = _choisir_position()
	global_position = arrivee + Vector2(0, -500)
	_tween.interpolate_property(self, "global_position", global_position, arrivee,
		DUREE_ARRIVEE, Tween.TRANS_BACK, Tween.EASE_OUT)
	_tween.start()
	_jouer_jingle()
	yield(_tween, "tween_all_completed")
	_gerbe()

	# Cadence = la recharge de l'arme (en images à 60 par seconde), déjà
	# ajustée par la vitesse d'attaque du joueur. Les 6 armes démarrent
	# décalées d'un sixième de cadence : une rafale continue plutôt que
	# 6 tirs pile en même temps.
	var cadence = max(0.12, _stats.cooldown / 60.0)
	for i in _cadences.size():
		_demarrer_arme(i, cadence, cadence * i / _cadences.size())
	yield(get_tree().create_timer(_duree, false), "timeout")
	_partir()


# --- Apparence -----------------------------------------------------------------
func _construire_apparence() -> void:
	_corps = Node2D.new()
	add_child(_corps)
	var calques = []
	if _fiche != null:
		for app in _fiche.item_appearances:
			if app != null and app.sprite != null:
				calques.append(app)
	calques.sort_custom(self, "_par_profondeur")
	var corps_pose = false
	for app in calques:
		# Les calques de profondeur négative passent DERRIÈRE le corps (cape, couettes)
		if not corps_pose and app.depth >= 0:
			_ajouter_sprite(TEX_CORPS)
			corps_pose = true
		_ajouter_sprite(app.sprite)
	if not corps_pose:
		_ajouter_sprite(TEX_CORPS)
	# La Magical Girl arrive transformée : visage sérieux. On cherche l'effet
	# Transformation sur sa fiche (la Rose Écarlate n'en a pas : rien ne change).
	if _fiche != null:
		for effet in _fiche.effects:
			if effet is EthmgEffetTransformation:
				effet.changer_visage(_corps.get_children(), true)
	# Les 6 armes, autour du corps comme celles d'un joueur. Chaque arme =
	# un pivot (qui tourne pour viser) + son image décalée vers l'avant.
	# Au repos, elles regardent toutes vers le joueur, comme le corps.
	for accroche in ACCROCHES:
		var pivot = Node2D.new()
		pivot.position = accroche
		var image = Sprite.new()
		image.texture = _image_arme
		image.position = Vector2(_decalage, 0)
		pivot.add_child(image)
		add_child(pivot)
		_armes.append(pivot)


func _par_profondeur(a, b) -> bool:
	return a.depth < b.depth


func _ajouter_sprite(texture: Texture) -> void:
	var s = Sprite.new()
	s.texture = texture
	_corps.add_child(s)


# A côté du joueur, du côté où il y a le plus de place, sans sortir de l'écran.
# Le rectangle visible se calcule avec la « transformation du canevas » (la
# caméra) : on la retourne pour passer de l'écran au monde.
func _choisir_position() -> Vector2:
	var centre = _joueur.global_position if is_instance_valid(_joueur) else Vector2.ZERO
	var ct = get_viewport().get_canvas_transform()
	var ecran = Rect2(ct.affine_inverse().xform(Vector2.ZERO),
		get_viewport().get_visible_rect().size / ct.get_scale())
	var place_droite = ecran.end.x - centre.x
	var place_gauche = centre.x - ecran.position.x
	_cote = 1.0 if place_droite >= place_gauche else -1.0
	var p = centre + Vector2(ECART * _cote, 0)
	p.x = clamp(p.x, ecran.position.x + MARGE_ECRAN, ecran.end.x - MARGE_ECRAN)
	p.y = clamp(p.y, ecran.position.y + MARGE_ECRAN, ecran.end.y - MARGE_ECRAN)
	# Il regarde vers le joueur : on retourne le CORPS s'il est à droite
	# (seulement le corps : les armes, elles, tournent librement pour viser)
	_corps.scale.x = -1.0 if _cote > 0 else 1.0
	for pivot in _armes:
		_viser(pivot, PI if _cote > 0 else 0.0)
	return p


# --- Combat ----------------------------------------------------------------------
func _demarrer_arme(i: int, cadence: float, retard: float) -> void:
	if retard > 0.0:
		yield(get_tree().create_timer(retard, false), "timeout")
	if not is_inside_tree():
		return
	_cadences[i].start(cadence)
	_tirer(i)


# Tourne une arme vers un angle. Vers la gauche, on retourne l'image à la
# verticale (flip_v) sinon elle serait la tête en bas : même astuce que le jeu.
func _viser(pivot: Node2D, angle: float) -> void:
	pivot.rotation = angle
	pivot.get_child(0).flip_v = cos(angle) < 0


func _tirer(i: int) -> void:
	if _stats == null or not is_instance_valid(_joueur):
		return
	var pivot = _armes[i]
	# Chaque arme vise une cible différente : l'arme n° i prend le i-ème
	# ennemi le plus proche (s'il y en a moins de 6, on reboucle)
	var cible = _cible_numero(i, pivot.global_position)
	if cible == null:
		return
	var direction = (cible.global_position - pivot.global_position).angle()
	_viser(pivot, direction)
	var depart = pivot.global_position + Vector2(cos(direction), sin(direction)) * (_decalage + LONGUEUR_DEVANT)
	_args_tir.deferred = false
	_args_tir.effects = []
	_args_tir.from_player_index = _player_index
	_args_tir.knockback_direction = Vector2(cos(direction), sin(direction))
	var projectile = WeaponService.spawn_projectile(depart, _stats, direction, _joueur, _args_tir)
	if _couleur != null and is_instance_valid(projectile):
		# Comme le Sceptre : on teinte le frisbee et on relance sa traînée
		var alpha = projectile._sprite.modulate.a
		projectile._sprite.modulate = Color(_couleur.r, _couleur.g, _couleur.b, alpha)
		if projectile.has_node("Trainee"):
			var trainee = projectile.get_node("Trainee")
			trainee.modulate = _couleur
			trainee.restart()
	if not _stats.shooting_sounds.empty():
		# Son un peu plus bas (-10 au lieu de -6) : 6 armes, ça fait du bruit
		SoundManager.play(Utils.get_rand_element(_stats.shooting_sounds), -10, 0.2)


# Le n-ième ennemi vivant le plus proche d'un point
func _cible_numero(n: int, depuis: Vector2):
	var ennemis = _ennemis_vivants()
	if ennemis.empty():
		return null
	# sort_custom trie avec notre fonction de comparaison _plus_proche, qui a
	# besoin du point de départ : on le range dans une variable avant
	_tri_depuis = depuis
	ennemis.sort_custom(self, "_plus_proche")
	return ennemis[n % ennemis.size()]


var _tri_depuis: Vector2 = Vector2.ZERO

func _plus_proche(a, b) -> bool:
	return a.global_position.distance_squared_to(_tri_depuis) < b.global_position.distance_squared_to(_tri_depuis)


func _ennemis_vivants() -> Array:
	var main = Utils.get_scene_node()
	if main == null or not "_entity_spawner" in main or main._entity_spawner == null:
		return []
	var ennemis = []
	for e in main._entity_spawner.get_all_enemies(false):
		if is_instance_valid(e) and not e.dead:
			ennemis.push_back(e)
	return ennemis


# --- Arrivée / départ --------------------------------------------------------------
func _partir() -> void:
	for minuteur in _cadences:
		minuteur.stop()
	_gerbe()
	_tween.interpolate_property(self, "global_position", global_position,
		global_position + Vector2(-_cote * 60, -500), DUREE_DEPART, Tween.TRANS_BACK, Tween.EASE_IN)
	_tween.interpolate_property(self, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0),
		DUREE_DEPART, Tween.TRANS_LINEAR, Tween.EASE_IN)
	_tween.start()
	yield(_tween, "tween_all_completed")
	queue_free()


# Petite gerbe d'étincelles (même principe que l'explosion de la cinématique)
func _gerbe() -> void:
	var g = CPUParticles2D.new()
	g.position = global_position
	g.z_index = 6
	g.local_coords = false
	g.texture = TEX_ETINCELLE
	g.amount = 16
	g.lifetime = 0.8
	g.one_shot = true
	g.explosiveness = 1.0
	g.spread = 180.0
	g.gravity = Vector2.ZERO
	g.initial_velocity = 260.0
	g.initial_velocity_random = 0.5
	g.damping = 300.0
	g.scale_amount = 0.4
	g.scale_amount_random = 0.5
	g.hue_variation = 0.1
	g.hue_variation_random = 1.0
	var mat = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = mat
	get_parent().add_child(g)
	g.emitting = true
	get_tree().create_timer(1.2, false).connect("timeout", g, "queue_free")


func _jouer_jingle() -> void:
	if _jingle == null:
		return
	if "loop" in _jingle:
		_jingle.loop = false
	var lecteur = AudioStreamPlayer.new()
	lecteur.stream = _jingle
	lecteur.bus = "Sound"
	get_parent().add_child(lecteur)
	lecteur.connect("finished", lecteur, "queue_free")
	lecteur.play()
