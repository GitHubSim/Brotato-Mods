extends "res://entities/units/player/player.gd"

# =============================================================================
#  Le joueur, pendant un interlude : l'étape « marche » (ethin_marche.gd)
#  peut le faire avancer tout seul jusqu'à un point, comme dans une
#  cinématique.
#
#  Le jeu demande à chaque image physique « où veut-il aller ? » à
#  get_movement() (unit.gd, qui lit la manette ou le clavier). Si une cible
#  de marche est notée pour ce joueur, on répond nous-mêmes : vers la cible.
#  Le personnage marche donc pour de vrai : vitesse, jambes, sens du dessin.
# =============================================================================

const ETHIN_MARCHE_API = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")


# Marche plus lente (ou plus rapide) : « Speed Factor » de l'étape marche
func get_move_speed() -> float:
	return .get_move_speed() * ETHIN_MARCHE_API.vitesse_marche(player_index)


# Vague 1 : le jeu appelle land() pour l'arrivée en parachute (animation
# « landing » + le parachute). Avec « Skip Landing », on ne fait rien : le
# personnage reste dans son animation de repos, déjà debout.
func land() -> void:
	if ETHIN_MARCHE_API.sans_atterrissage():
		return
	.land()


func get_movement() -> Vector2:
	var cible = ETHIN_MARCHE_API.cible_marche(player_index)
	if cible == null:
		return .get_movement()
	var vers = cible - global_position
	return vers.normalized() if vers.length() > 6.0 else Vector2.ZERO
