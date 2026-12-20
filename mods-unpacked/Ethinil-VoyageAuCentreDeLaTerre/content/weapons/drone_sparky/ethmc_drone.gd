extends "res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/weapons/flingue_laser/ethmc_sparky.gd"

# =============================================================================
#  SPARKY, LE DRONE DU PILOTE (lot 3, 17/12).
#
#  C'est le même laser que le flingue Sparky (rayon continu, surchauffe,
#  décharge, alarme) : on HÉRITE de ethmc_sparky.gd et on ne change que
#  l'allure. Le rayon part du « Muzzle », qui est posé sur la lentille du
#  drone dans chaque scène (ethmc_drone_1.tscn à _4.tscn).
#  Ce qui change ici : le drone FLOTTE, il monte et descend doucement.
#  Chaque drone a son propre décalage (phase) : avec 6 drones, ils ne
#  bougent pas tous en même temps.
#
#  La radiocommande, elle, n'est pas une arme : c'est un dessin posé sur la
#  patate du Pilote (ethmc_radiocommande_appearance.tres).
#
#  Unity : une classe qui hérite de la classe du flingue et ajoute un
#  petit Mathf.Sin dans Update().
# =============================================================================

# Réglables dans l'Inspecteur (sur la scène du drone)
export(float, 0.0, 10.0) var flottement_hauteur = 3.0     # en pixels
export(float, 0.1, 5.0) var flottement_vitesse = 1.6      # allers-retours par seconde
var _ethmc_phase: = 0.0
# Position du bout du canon (Muzzle) telle que posée dans la scène
var _ethmc_muzzle_base = null


func _ready() -> void:
	# (le _ready du flingue est appelé tout seul avant celui-ci)
	_ethmc_phase = randf() * TAU


func _process(delta: float) -> void:
	# (le _process du flingue aussi : rayon, surchauffe…)
	_ethmc_phase += delta * flottement_vitesse * TAU
	# « offset » déplace seulement le DESSIN, pas le nœud : le jeu garde
	# la main sur la position de l'arme
	sprite.offset.y = sin(_ethmc_phase) * flottement_hauteur
	_ethmc_maj_muzzle()


# Le BOUT DU CANON doit suivre le dessin.
# Quand le drone vise à gauche, le jeu tourne l'arme de 180° et RETOURNE
# le dessin (flip_v) pour que l'hélice reste en haut. Mais flip_v ne
# retourne que le dessin, PAS ses enfants : le Muzzle, posé sous la
# lentille (y = +9), se retrouvait au-dessus après le demi-tour, et le
# laser partait à côté du canon. (Le vieux flingue avait y = 0 : le
# problème ne se voyait pas.) On inverse donc le y du Muzzle quand le
# dessin est retourné, et on lui ajoute le flottement.
func _ethmc_maj_muzzle() -> void:
	if _ethmc_muzzle_base == null:
		_ethmc_muzzle_base = muzzle.position
	var signe = -1.0 if sprite.flip_v else 1.0
	muzzle.position = Vector2(_ethmc_muzzle_base.x, _ethmc_muzzle_base.y * signe + sprite.offset.y)


# -----------------------------------------------------------------------------
#  CIBLE : comme une arme NORMALE du jeu (weapons/weapon.gd), pas comme
#  Sparky le flingue. L'ennemi le plus proche DU DRONE, recalculé à chaque
#  image (le jeu ne l'appelle pas pendant un tir : la cible est gardée le
#  temps du tir). Pas de verrou, pas de répartition entre drones (essayée le
#  18/12 : les 6 drones tiraient sur 6 ennemis au lieu d'en tuer un).
#  On remplit quand même _ethmc_verrou : le rayon de Sparky s'en sert.
# -----------------------------------------------------------------------------
func get_direction_and_calculate_target() -> float:
	_ethmc_verrou = null
	if _targets_in_range.size() > 0:
		var plus_proche = Utils.get_nearest_no_max(_targets_in_range, global_position, current_stats.min_range)
		# (la zone de détection est plus grande que la portée de tir)
		if plus_proche[0] != null and _ethmc_vivant(plus_proche[0]) and global_position.distance_to(plus_proche[0].global_position) <= get_max_range():
			_ethmc_verrou = plus_proche[0]
	if _ethmc_verrou == null:
		_current_target = []
		return rotation if _is_shooting else _current_idle_angle
	_current_target = [_ethmc_verrou, global_position.distance_to(_ethmc_verrou.global_position)]
	return (Utils.get_target_position(_ethmc_verrou, global_position) - global_position).angle()
