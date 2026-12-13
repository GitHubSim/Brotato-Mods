extends "res://ui/menus/run/end_run.gd"

# =============================================================================
#  Écran de fin de partie (solo) : comme en boutique, les objets INSTALLÉS
#  de 8R0-DR1LL sont montrés dans les 6 tas de ferraille, pas dans la liste.
#
#  Le _ready du jeu remplit déjà la liste des objets ; le nôtre est appelé
#  juste après (Godot 3 appelle le _ready du parent puis celui de
#  l'enfant) : on la remplit à nouveau avec notre liste « à afficher ».
#  (Le jeu, lui, trie la liste une image plus tard : il triera la nôtre.)
# =============================================================================

const ETHMC_PIECES_FIN = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")
const ETHMC_TAS_FIN = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_tas.gd")


func _ready() -> void:
	if not ETHMC_PIECES_FIN.est_le_perso(0):
		return
	var objets = ETHMC_TAS_FIN.liste_affichee(0, RunData.get_player_items(0))
	_items_container.set_data("ITEMS", Category.ITEM, objets, true, true)
