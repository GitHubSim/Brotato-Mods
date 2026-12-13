extends PlayerEffectBehavior

# =============================================================================
#  Purification du Cristal stellaire : toutes les X secondes, une onde
#  lumineuse part de la patate et détruit les projectiles ennemis proches.
#
#  Modèle : la Lanterne d'Abyssal Terrors
#  (res://effect_behaviors/player/knockback_aura_effect_behavior.gd).
#  C'est un « comportement de joueur » (PlayerEffectBehavior) : une petite
#  scène que player.gd ajoute à la patate au début de chaque vague, si
#  should_add_on_spawn() répond oui. mod_main.gd l'a ajoutée à la liste du
#  jeu (EffectBehaviorService.player_effect_behaviors).
#
#  Comment on trouve les projectiles : la zone (Area2D « Zone ») écoute la
#  couche de collision 16, celle des hitbox des projectiles ennemis
#  (voir projectiles/bullet_enemy/enemy_projectile.tscn).
#
#  Comment on les annule proprement : comme le Sabre laser, avec
#  projectile.stop(true). Le jeu RECYCLE ses projectiles (une réserve, le
#  « pool ») : stop() les range dans la réserve au lieu de les détruire.
#  Le « true » veut dire « comme s'il sortait de l'écran » : pas de flaque.
# =============================================================================

const EthmgEffetPurification = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/effects/mg_effet_purification.gd")
const TEX_ETINCELLE = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/transformation/mg_etincelle.png")
const POST_IT = "ethinil_transformation"
const DUREE_ONDE = 0.6      # durée de l'onde (animation ET balayage), en secondes

export(AudioStream) var son = null

var _effet = null
var _compteur: float = 0.0
var _temps_onde: float = -1.0   # temps depuis le départ de l'onde (-1 = pas d'onde)

onready var _zone: Area2D = $Zone
onready var _collision: CollisionShape2D = $Zone/Collision
onready var _onde: Sprite = $Onde
onready var _tween: Tween = $Tween


# Appelé par player.gd au début de la vague : on ne reste que si le joueur
# possède un objet avec l'effet Purification
func should_add_on_spawn() -> bool:
	return _trouver_effet() != null


func _ready() -> void:
	_effet = _trouver_effet()
	if _effet == null:
		return
	# Une forme neuve pour CETTE patate (sinon toutes les instances de la
	# scène partageraient le même cercle)
	var cercle = CircleShape2D.new()
	cercle.radius = _effet.rayon
	_collision.shape = cercle
	_onde.visible = false


func _physics_process(delta: float) -> void:
	if _effet == null or _parent == null:
		return
	_compteur += delta
	if _compteur >= _intervalle():
		_compteur = 0.0
		_lancer_onde()
	if _temps_onde >= 0.0:
		_balayer(delta)


# 7 s pour tout le monde, 5 s si la patate porte un post-it accepté
# (posé à la mi-vague par la transformation de la Magical Girl)
func _intervalle() -> float:
	if _parent.has_meta(POST_IT) and _effet.transformations_acceptees.has(_parent.get_meta(POST_IT)):
		return _effet.intervalle_transformee
	return _effet.intervalle


# L'onde ne détruit plus tout d'un coup à l'instant T : elle GRANDIT pendant
# DUREE_ONDE et détruit, à chaque image, les projectiles que son bord a
# atteints. Elle attrape donc aussi les tirs qui arrivent pendant qu'elle
# s'étend, et ce qu'on voit (l'anneau) correspond à ce qui se passe.
func _lancer_onde() -> void:
	if _parent.dead or _parent.cleaning_up:
		return
	_temps_onde = 0.0
	_animer_onde()
	if son != null:
		SoundManager.play(son, -10, 0.1)


func _balayer(delta: float) -> void:
	_temps_onde += delta
	var t = min(_temps_onde / DUREE_ONDE, 1.0)
	# Même courbe que l'animation de l'anneau (rapide au début, puis ralentit)
	var rayon_actuel = _effet.rayon * (1.0 - (1.0 - t) * (1.0 - t))
	for area in _zone.get_overlapping_areas():
		var projectile = area.get_parent()
		if _annulable(projectile) and projectile.global_position.distance_to(global_position) <= rayon_actuel:
			_etincelle(projectile.global_position)
			projectile.stop(true)
	if t >= 1.0:
		_temps_onde = -1.0


# Même tri que le Sabre laser (is_deflectable) : un vrai projectile ennemi,
# en vol, encore actif. On laisse les projectiles « tournants » (ceux qui
# orbitent autour d'un ennemi) : le jeu les gère à part.
func _annulable(projectile) -> bool:
	return (
		is_instance_valid(projectile)
		and projectile is EnemyProjectile
		and not projectile is EnemyProjectileRotating
		and projectile.is_inside_tree()
		and projectile.has_meta("pool_id")
		and projectile.velocity != Vector2.ZERO
		and projectile._hitbox.active
	)


# L'onde : un anneau irisé qui grandit jusqu'au bord de la zone et s'efface
func _animer_onde() -> void:
	var taille_finale = (_effet.rayon * 2.0) / _onde.texture.get_width()
	_onde.visible = true
	_tween.stop_all()
	_tween.interpolate_property(_onde, "scale", Vector2.ZERO,
		Vector2(taille_finale, taille_finale), DUREE_ONDE, Tween.TRANS_QUAD, Tween.EASE_OUT)
	_tween.interpolate_property(_onde, "modulate", Color(1, 1, 1, 0.9),
		Color(1, 1, 1, 0), DUREE_ONDE, Tween.TRANS_QUAD, Tween.EASE_IN)
	_tween.start()


# Une petite étincelle là où un projectile disparaît. Rangée dans la scène de
# combat (pas sur la patate) pour qu'elle reste sur place.
func _etincelle(pos: Vector2) -> void:
	var scene = get_tree().current_scene
	if scene == null:
		return
	var e = Sprite.new()
	e.texture = TEX_ETINCELLE
	e.position = pos   # la scène de combat est à l'origine : position = position dans le monde
	e.z_index = 50
	e.scale = Vector2(0.5, 0.5)
	var t = Tween.new()
	e.add_child(t)
	scene.add_child(e)
	t.interpolate_property(e, "scale", Vector2(0.5, 0.5), Vector2.ZERO, 0.35,
		Tween.TRANS_QUAD, Tween.EASE_IN)
	t.interpolate_property(e, "rotation", 0.0, 1.5, 0.35)
	t.connect("tween_all_completed", e, "queue_free")
	t.start()


# Cherche l'effet Purification dans les objets du joueur
func _trouver_effet():
	if _player_index < 0:
		return null
	for item in RunData.get_player_items(_player_index):
		for effet in item.effects:
			if effet is EthmgEffetPurification:
				return effet
	return null
