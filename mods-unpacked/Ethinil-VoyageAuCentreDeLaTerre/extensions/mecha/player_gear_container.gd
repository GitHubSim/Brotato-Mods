extends "res://ui/menus/shop/player_gear_container.gd"

# =============================================================================
#  Inventaire du joueur (boutique, fin de vague…) : pour 8R0-DR1LL, les
#  objets INSTALLÉS sont rangés dans les 6 tas de ferraille au lieu de la
#  liste normale (voir content/characters/8r0_drill/ethmc_tas.gd).
#
#  Le jeu appelle set_items_data(liste des objets) chaque fois qu'il
#  (ré)affiche l'inventaire : on lui passe notre liste « à afficher » à la
#  place. C'est une fonction ordinaire : on appelle la version du jeu avec
#  le point (.set_items_data).
# =============================================================================

const ETHMC_PIECES_INVENTAIRE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")
const ETHMC_TAS = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_tas.gd")


func set_items_data(items: Array) -> void:
	if ETHMC_PIECES_INVENTAIRE.est_le_perso(player_index):
		items = ETHMC_TAS.liste_affichee(player_index, items)
	.set_items_data(items)


# COOP : la zone des armes a d'habitude 1 ligne (le jeu passe à 2 lignes
# quand un joueur a trop d'armes). 8R0-DR1LL n'a qu'une arme : on lui donne
# toujours 2 lignes, pour que le bouton du mecha, posé à droite de l'arme,
# soit plus grand (voir extensions/coop_shop.gd).
func _resize_weapons_container(nb_of_weapons: int) -> void:
	._resize_weapons_container(nb_of_weapons)
	if RunData.is_coop_run and ETHMC_PIECES_INVENTAIRE.est_le_perso(player_index):
		weapons_container.reserve_row_count = 2
