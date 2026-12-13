extends "res://singletons/item_service.gd"

# =============================================================================
#  Extension de ItemService (le singleton qui choisit les armes et objets
#  proposés). update_pools() est appelée par le jeu juste après avoir rempli
#  la liste des candidats (« pool ») : on y retire les armes bannies par un
#  effet « Bannir » (ethtr_effet_bannir.gd) du personnage.
#
#  update_pools est une fonction ORDINAIRE (pas _ready/_process) : il FAUT
#  appeler la version du jeu avec le point.
# =============================================================================

const ETHTR_BANNIR = preload("res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_bannir.gd")


func update_pools(pool: Array, backup_pool: Array, player_index: int, item_tier: int, type: int) -> void:
	.update_pools(pool, backup_pool, player_index, item_tier, type)
	if type != TierData.WEAPONS:
		return
	var perso = RunData.get_player_character(player_index)
	if perso == null:
		return
	for effet in perso.effects:
		if effet is ETHTR_BANNIR:
			_ethtr_trier(pool, effet)
			_ethtr_trier(backup_pool, effet)


# Retire SUR PLACE (le jeu garde ses tableaux : on ne doit pas en créer un
# nouveau). On part de la fin pour que remove(i) ne décale pas la suite.
func _ethtr_trier(liste: Array, effet) -> void:
	for i in range(liste.size() - 1, -1, -1):
		if effet.bannit(liste[i]):
			liste.remove(i)
