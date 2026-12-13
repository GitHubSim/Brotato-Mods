extends "res://effect_behaviors/enemies/charm_enemy_effect_behavior.gd"

# =============================================================================
#  Extension (ModLoader) du « charme » des ennemis du jeu.
#
#  Le jeu ne pose ce petit comportement sur les ennemis que si quelqu'un PEUT
#  charmer (une arme comme la Flûte ou la Rose, ou le perso Romantique).
#  La Rose Écarlate charme avec ses coups critiques (Coup de grâce), quelle
#  que soit son arme : on ajoute donc « ou si un joueur joue la Rose
#  Écarlate » à la condition du jeu. Le charme lui-même reste celui du jeu
#  (fonction charm()), appelé depuis extensions/main.gd.
# =============================================================================

const ETHMG_PERSO_ROSE_ECARLATE = "character_ethmg_rose_ecarlate"


func should_add_on_spawn() -> bool:
	if .should_add_on_spawn():
		return true
	for player_index in RunData.get_player_count():
		var perso = RunData.get_player_character(player_index)
		if perso != null and perso.my_id == ETHMG_PERSO_ROSE_ECARLATE:
			return true
	return false
