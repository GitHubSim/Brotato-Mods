extends "res://weapons/ranged/ranged_weapon.gd"

# =============================================================================
#  Script de la Rose (posé sur la racine de rose.tscn)
#
#  Une arme à distance normale (même script de base que la Flûte ou le
#  Sceptre : ranged_weapon.gd). Le charme, lui, ne demande AUCUN code : c'est
#  un effet du jeu (null_charm_effect.gd, clé "charm_on_hit"), posé dans les
#  Effects de chaque fiche d'arme, comme sur la Flûte d'Abyssal Terrors.
#
#  Notre seul ajout : le bonus « de couple ». Si la patate qui tient la Rose
#  est la Magical Girl ou la Rose Écarlate, les roses percent 1 ennemi de plus.
#  Ici on ne regarde PAS la transformation (pas de post-it) mais le
#  personnage joué : c'est un bonus permanent pour ces deux patates.
# =============================================================================

# Ennemis percés en plus pour les deux patates du couple
export(int) var percage_couple = 1
# Identifiants (my_id) des personnages qui ont le bonus
export(Array, String) var persos_couple = ["character_ethmg_magical_girl", "character_ethmg_rose_ecarlate"]


func shoot() -> void:
	if not _ethmg_est_du_couple():
		.shoot()
		return
	# Comme pour le frisbee du Sceptre : on change le perçage juste le temps
	# du tir, puis on remet la valeur d'origine
	var percage_normal = current_stats.piercing
	current_stats.piercing = percage_normal + percage_couple
	.shoot()
	current_stats.piercing = percage_normal


# Le personnage joué par le propriétaire de l'arme fait-il partie du couple ?
func _ethmg_est_du_couple() -> bool:
	if player_index < 0:
		return false
	var perso = RunData.get_player_character(player_index)
	return perso != null and perso.my_id in persos_couple
