extends "res://ui/menus/shop/item_description.gd"

# =============================================================================
#  Extension de la fiche d'un objet / d'une arme (nom, icône, catégorie,
#  effets), dans la boutique, le menu pause, le choix de l'arme…
#
#  Sous le nom d'une arme, le jeu écrit la liste de ses classes
#  (« Lame, Contondant, … »). Au-delà de 3 classes, la ligne est trop longue
#  et se fait couper. Pour ces armes-là, on écrit simplement « Multiclasse ».
#  Le détail des classes reste dans le panneau des classes (au survol).
#
#  set_item est une fonction ordinaire : on appelle d'abord la version du jeu
#  avec le point, puis on retouche seulement la ligne de catégorie.
# =============================================================================

const ETHCC_CLASSES_MAX = 3
const ETHCC_MULTICLASSE = {"fr": "Multiclasse", "en": "Multiclass"}


func set_item(item_data: ItemParentData, player_index: int, item_count: = 1) -> void:
	.set_item(item_data, player_index, item_count)
	if _category == null or not (item_data is WeaponData):
		return
	if item_data.sets.size() <= ETHCC_CLASSES_MAX:
		return
	# Arme encore « silhouette » dans le codex : le jeu a vidé la ligne, on n'y touche pas
	if _category.text == "":
		return
	var langue = TranslationServer.get_locale().substr(0, 2)
	_category.text = ETHCC_MULTICLASSE.get(langue, ETHCC_MULTICLASSE.en)
