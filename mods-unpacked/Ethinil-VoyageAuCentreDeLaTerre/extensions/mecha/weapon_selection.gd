extends "res://ui/menus/run/weapon_selection.gd"

# =============================================================================
#  Écran « choix de l'arme de départ » : Sparky le drone est toujours
#  choisissable par le Pilote, même s'il n'est pas « débloqué » dans la
#  sauvegarde (il se débloque pour les autres en gagnant avec le Pilote).
#
#  Le jeu filtre la liste avec ProgressData.weapons_unlocked (la sauvegarde).
#  On ne touche PAS à la sauvegarde : on ajoute seulement nos armes à la liste
#  renvoyée, et seulement pour notre personnage. (Même méthode que le Super
#  Guerrier : les deux extensions s'enchaînent sans se gêner.)
# =============================================================================

const ETHMC_ID_PERSO = "character_ethmc_8r0_drill"


func _get_unlocked_elements(player_index: int) -> Array:
	# Le point devant = on appelle la version du jeu (ou d'un autre mod)
	var liste = ._get_unlocked_elements(player_index)
	var perso = RunData.get_player_character(player_index)
	if perso == null or perso.my_id != ETHMC_ID_PERSO:
		return liste
	# Seulement NOS armes (Sparky le drone) : les armes du jeu proposées au
	# Pilote (Pistolet, Revolver…) restent soumises aux déblocages normaux
	for arme in perso.starting_weapons:
		if arme.my_id.begins_with("weapon_ethmc_") and not liste.has(arme.my_id_hash):
			liste.push_back(arme.my_id_hash)
	return liste
