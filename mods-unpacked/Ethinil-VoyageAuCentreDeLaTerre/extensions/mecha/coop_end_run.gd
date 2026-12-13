extends "res://ui/menus/run/coop_end_run.gd"

# =============================================================================
#  Écran de fin de partie COOP : comme en solo (extensions/end_run.gd), les
#  objets INSTALLÉS de chaque joueur 8R0-DR1LL sont montrés dans SES 6 tas
#  de ferraille. L'écran solo (end_run.gd) ne connaît que le joueur 1 ;
#  l'écran coop a une colonne par joueur (player_containers).
#
#  Le _ready du jeu remplit déjà chaque colonne et donne le focus de chaque
#  manette au 1er objet. Le nôtre passe juste après : on remplit à nouveau
#  la liste des objets avec notre liste « à afficher ». Les anciennes cases
#  sont détruites à la fin de l'image : on attend une image avant de
#  redonner le focus, sinon la manette viserait une case supprimée.
# =============================================================================

const ETHMC_PIECES_FIN_COOP = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")
const ETHMC_TAS_FIN_COOP = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_tas.gd")


func _ready() -> void:
	var a_refaire = []
	for player_index in RunData.get_player_count():
		if not ETHMC_PIECES_FIN_COOP.est_le_perso(player_index):
			continue
		var colonne = player_containers[player_index]
		var objets = ETHMC_TAS_FIN_COOP.liste_affichee(player_index, RunData.get_player_items(player_index))
		colonne.items_container.set_data("ITEMS", Category.ITEM, objets, true, true)
		a_refaire.append(colonne)
	if a_refaire.empty():
		return
	yield(get_tree(), "idle_frame")
	for colonne in a_refaire:
		if is_instance_valid(colonne):
			colonne.focus()
