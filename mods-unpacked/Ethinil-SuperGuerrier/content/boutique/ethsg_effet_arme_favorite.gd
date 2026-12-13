extends "res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_cache.gd"

# =============================================================================
#  Effet « arme favorite » du Super Guerrier (caché : aucune ligne sur la
#  fiche, comme le bonus de recherche de la Magical Girl).
#
#  Posé dans les Effects du personnage. Chaque fois que la boutique tire une
#  ARME d'un rang où « Weapon Id » existe (le Poing de puissance n'existe
#  qu'en rang III et IV), il y a « Chance » qu'elle soit remplacée par cette
#  arme, du même rang. Le travail est fait par extensions/item_service.gd.
#
#  Rien ne change aux rangs I et II : le jeu ne propose pas de Poing de
#  puissance avant que la boutique tire des armes rares.
# =============================================================================

# Id de l'arme favorisée (le même pour tous ses rangs : « weapon_id » dans
# ses fiches de données). Poing de puissance : weapon_power_fist.
export(String) var weapon_id = "weapon_power_fist"
# Probabilité (0 à 1) qu'une arme tirée d'un rang possible devienne celle-ci
export(float, 0.0, 1.0) var chance = 0.3


static func get_id() -> String:
	return "ethsg_arme_favorite"
