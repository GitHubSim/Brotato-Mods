extends "res://ui/menus/shop/item_description.gd"

# =============================================================================
#  En-tête de la fiche (sous le nom) pour les QUÊTES (mod Ethinil-Quests).
#  Le jeu y écrit la catégorie (« Objet », « Unique », la classe d'une
#  arme…). Pour une quête, on écrit :
#    - « Quête » ;
#    - « Indisponible » quand le perso
#      du joueur ne peut pas la prendre (carte grisée). Le bouton du jeu a
#      une largeur fixe : la phrase entière est en haut de la fiche
#      (content/ethq_effet_indispo.gd).
#  Rien pour « Aucune quête ».
#  Fonction ORDINAIRE du jeu : on appelle la version du jeu d'abord (« . »),
#  puis on remplace le texte.
# =============================================================================

const ETHQ_ID_AUCUNE = "item_ethq_aucune"


func set_item(item_data: ItemParentData, player_index: int, item_count: = 1) -> void:
	.set_item(item_data, player_index, item_count)
	if item_data == null or _category == null or not item_data.has_method("accepte_perso"):
		return
	# Codex : une quête pas encore découverte reste en silhouette (« ??? »)
	if _category.text == "" and _name.text == "???":
		return
	if item_data.my_id == ETHQ_ID_AUCUNE:
		_category.text = ""
		return
	var perso = null
	if player_index >= 0 and player_index < RunData.get_player_count():
		perso = RunData.get_player_character(player_index)
	if perso != null and not item_data.accepte_perso(perso):
		_category.text = tr("ETHQ_INDISPONIBLE_COURT")
	else:
		_category.text = tr("ETHQ_QUETE")
