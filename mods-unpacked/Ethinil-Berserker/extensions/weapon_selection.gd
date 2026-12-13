extends "res://ui/menus/run/weapon_selection.gd"

# =============================================================================
#  Écran « choix de l'arme de départ » : toutes les armes de départ du
#  Berserker sont choisissables, même celles que le joueur n'a pas encore
#  débloquées dans sa partie (la hachette est verrouillée par défaut dans le
#  jeu).
#
#  Le jeu filtre la liste avec ProgressData.weapons_unlocked (la sauvegarde).
#  On ne touche PAS à la sauvegarde : on ajoute seulement nos armes à la liste
#  renvoyée, et seulement pour notre personnage.
#
#  Lot B (28/11) : le Berserker a de nouveau des armes normales à choisir.
#  La hache-démon est une QUÊTE (mod Ethinil-Quests) qui impose son arme :
#  c'est le mod Quests qui saute ce choix pour le joueur qui l'a prise
#  (« Skip Weapon Selection »). L'ancien saut d'écran du Berserker est retiré.
# =============================================================================

const ETHBK_ID_PERSO = "character_ethbk_berserker"


func _get_unlocked_elements(player_index: int) -> Array:
	# Le point devant = on appelle la version du jeu (ou d'un autre mod)
	var liste = ._get_unlocked_elements(player_index)
	var perso = RunData.get_player_character(player_index)
	if perso == null or perso.my_id != ETHBK_ID_PERSO:
		return liste
	for arme in perso.starting_weapons:
		if not liste.has(arme.my_id_hash):
			liste.push_back(arme.my_id_hash)
	return liste
