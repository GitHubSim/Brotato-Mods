extends "res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_texte.gd"

# =============================================================================
#  Effet de personnage « Refus permanent » (bibliothèque Transformations) :
#  comme l'effet de forme « Refus de consommables », mais TOUTE la partie,
#  transformé ou non (ex. le Loup-garou carnivore : jamais de fruits).
#
#  Il hérite de l'effet « Texte » : il affiche aussi sa ligne dans la
#  description (case « Text Key »).
#
#  Pourquoi ne pas compter les refus comme la forme (set_meta) ? Parce que
#  le jeu n'appelle apply() des effets du perso qu'UNE fois, au début de la
#  partie. Si on quitte et qu'on reprend la partie sauvegardée, ce compteur
#  aurait disparu. Ici, c'est extensions/run_data.gd qui regarde directement
#  les effets du perso à chaque fois : le perso est toujours là, même après
#  une reprise.
# =============================================================================

export(Array, String) var refused_consumables = ["consumable_fruit"]


static func get_id() -> String:
	return "ethtr_refus_permanent"


func refuse(consumable_data) -> bool:
	return refused_consumables.has(consumable_data.my_id)
