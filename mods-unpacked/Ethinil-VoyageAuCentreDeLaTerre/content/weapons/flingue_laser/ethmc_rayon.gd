extends "res://projectiles/player_projectile.gd"

# =============================================================================
#  Le RAYON de Sparky côté dégâts : un VRAI projectile du jeu (copie de la
#  balle du Pistolet Laser), simplement INVISIBLE. Comme c'est un projectile
#  normal, tout ce qui touche aux projectiles marche dessus : Perforation
#  (Balle Tranchante), Rebond, Perforation/Rebond sur coup critique
#  (Cache-Oeil), etc.
#
#  Le rayon ne se laisse PAS arrêter par un ennemi qui passe devant : il
#  reste sur la cible verrouillée de Sparky jusqu'à l'achever. Pour ça, le
#  projectile ne part pas du canon : il APPARAÎT directement sur la cible,
#  et continue tout droit (Perforation) ou rebondit (Rebond) à partir d'elle.
#  C'est l'arme (ethmc_sparky.gd) qui dessine le rayon depuis le canon.
# =============================================================================


# Rayon de la zone qui touche : petit, pour toucher la cible et pas son
# voisin collé à elle (la balle du jeu fait 44 px de rayon)
const RAYON_IMPACT = 12.0


func _ready() -> void:
	_sprite.visible = false
	# Une forme À NOUS : celle de la scène est partagée par tous les
	# projectiles du jeu, on ne doit pas la modifier
	var forme = CircleShape2D.new()
	forme.radius = RAYON_IMPACT
	_hitbox._collision.shape = forme


func shoot_ex(p_from, pos, p_velocity, p_rotation, p_weapon_stats, damage_tracking_key, effects, hitbox_args, knockback_direction) -> void:
	.shoot_ex(p_from, pos, p_velocity, p_rotation, p_weapon_stats, damage_tracking_key, effects, hitbox_args, knockback_direction)
	if is_instance_valid(p_from) and p_from.has_method("_ethmc_cible"):
		var cible = p_from._ethmc_cible()
		if cible != null and p_from._ethmc_vivant(cible):
			# Au centre du corps (la position d'un ennemi est à ses pieds)
			spawn_position = p_from.ethmc_centre(cible)
			global_position = spawn_position
	_ethmc_courte_vie()
	_ethmc_premier_coup = true


# Le rayon n'est pas une balle qui VOLE : il apparaît sur sa cible, la
# touche, et c'est tout. Le jeu, lui, laisse voler un projectile sur toute
# sa portée (+ 100 px) : après la cible, il continuait tout droit et
# touchait des ennemis loin derrière. On lui laisse donc juste le temps de
# toucher (quelques images), presque immobile.
const VIE = 0.08          # secondes
const VITESSE_RESIDUELLE = 60.0


func _ethmc_courte_vie() -> void:
	velocity = velocity.normalized() * VITESSE_RESIDUELLE
	_time_until_max_range = VIE


# REBOND : le jeu fait rebondir vers un ennemi AU HASARD sur toute la carte.
# Le rayon, lui, SAUTE vers l'ennemi LE PLUS PROCHE de celui qu'il vient de
# toucher (le voisin collé à la cible ; plus loin seulement s'il n'y a
# personne à côté), et y apparaît directement. Règles du jeu gardées : un
# rebond en moins, dégâts réduits, pas de recul, pas deux fois le même.
func bounce(thing_hit: Node) -> void:
	_bounce -= 1
	if not _ethmc_sauter(thing_hit):
		stop()
		return
	if _hitbox.damage > 0:
		_hitbox.damage = max(1, _hitbox.damage - (_hitbox.damage * _weapon_stats.bounce_dmg_reduction))


# VOL DE VIE seulement sur la touche PRINCIPALE (la cible du rayon), pas
# sur les rebonds ni les perforations. Le jeu tire au sort le vol de vie
# dans le ._on_Hitbox_hit_something du parent, avec la stat « lifesteal » de
# l'arme : pour les touches suivantes, on la met à 0 le temps de l'appel,
# puis on la remet (rien d'autre ne tourne entre les deux).
var _ethmc_premier_coup: = true


func _on_Hitbox_hit_something(thing_hit: Node, damage_dealt: int) -> void:
	var etait_perforation = _bounce <= 0 and _piercing > 0
	var vol_de_vie = _weapon_stats.lifesteal
	if not _ethmc_premier_coup:
		_weapon_stats.lifesteal = 0.0
	_ethmc_premier_coup = false
	._on_Hitbox_hit_something(thing_hit, damage_dealt)
	_weapon_stats.lifesteal = vol_de_vie
	# Perforation : le jeu a retiré 1 et réduit les dégâts. Le rayon TRAVERSE :
	# il continue TOUT DROIT vers l'ennemi juste derrière (dans l'axe, à
	# courte distance). Personne derrière : il s'arrête (le trait ne se
	# prolonge pas dans le vide).
	if etait_perforation and not _ethmc_perforer(thing_hit):
		stop()


const PERCE_DISTANCE = 180.0   # px derrière la cible, au plus
const PERCE_ANGLE = 0.45        # radians (~25°) de part et d'autre de l'axe


# L'ennemi le plus proche DERRIÈRE celui qu'on vient de toucher, dans la
# direction du rayon. false = personne.
func _ethmc_perforer(thing_hit: Node) -> bool:
	var spawner = thing_hit.get("_entity_spawner_ref")
	if spawner == null or velocity.length() < 0.01:
		return false
	var axe = velocity.normalized()
	var depuis = _ethmc_centre(thing_hit)
	var meilleur = null
	var meilleure_distance = INF
	for ennemi in spawner.enemies:
		if not is_instance_valid(ennemi) or ennemi == thing_hit:
			continue
		if _hitbox.ignored_objects.has(ennemi) or ("dead" in ennemi and ennemi.dead):
			continue
		var vers = _ethmc_centre(ennemi) - depuis
		var d = vers.length()
		if d < 1.0 or d > PERCE_DISTANCE or abs(axe.angle_to(vers)) > PERCE_ANGLE:
			continue
		if d < meilleure_distance:
			meilleure_distance = d
			meilleur = ennemi
	if meilleur == null:
		return false
	global_position = _ethmc_centre(meilleur)   # même direction : tout droit
	_time_until_max_range = VIE
	return true


# Fait apparaître le rayon sur le voisin le plus proche. false = personne.
func _ethmc_sauter(thing_hit: Node) -> bool:
	var cible = _ethmc_plus_proche(thing_hit)
	if cible == null:
		return false
	var arrivee = _ethmc_centre(cible)
	velocity = Vector2.RIGHT.rotated((arrivee - global_position).angle()) * VITESSE_RESIDUELLE
	rotation = velocity.angle()
	global_position = arrivee
	set_knockback_vector(Vector2.ZERO, 0.0, 0.0)
	_time_until_max_range = VIE
	return true


func _ethmc_plus_proche(thing_hit: Node) -> Node2D:
	var spawner = thing_hit.get("_entity_spawner_ref")
	if spawner == null:
		return null
	var meilleur = null
	var meilleure_distance = INF
	for ennemi in spawner.enemies:
		if not is_instance_valid(ennemi) or ennemi == thing_hit:
			continue
		if _hitbox.ignored_objects.has(ennemi) or ("dead" in ennemi and ennemi.dead):
			continue
		var d = ennemi.global_position.distance_squared_to(thing_hit.global_position)
		if d < meilleure_distance:
			meilleure_distance = d
			meilleur = ennemi
	return meilleur


# Centre du corps (la position d'un ennemi est à ses pieds)
func _ethmc_centre(ennemi) -> Vector2:
	var zone = ennemi.get("_hurtbox")
	if zone != null and is_instance_valid(zone):
		for enfant in zone.get_children():
			if enfant is CollisionShape2D:
				return enfant.global_position
		return zone.global_position
	return ennemi.global_position
