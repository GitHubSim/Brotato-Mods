extends "res://ui/menus/shop/shop_item.gd"

# =============================================================================
#  Objets de la boutique : petites icônes « ça te concerne ».
#
#  Le jeu sait déjà mettre UNE petite icône à droite du prix (bouton
#  d'achat) : la Fée, le Cinglé (Curious), le Roi… (ItemService.
#  get_icon_for_duplicate_shop_item). Le bouton d'achat est un
#  ButtonWithIcon : [prix] [pièce] [AdditionalIcon], dans un HBoxContainer,
#  et il s'élargit tout seul selon ce qu'il contient.
#
#  On ajoute nos icônes APRÈS celle du jeu (elles se
#  cumulent, côte à côte) :
#    - l'objet donne du Vol de vie   -> tête du démon de la hache (celle de
#      la morsure), pour tout joueur qui porte la hache (stades 1-4 : le vol
#      de vie la nourrit ; au stade 5 il redevient normal, pas d'icône)
#    - l'objet donne des Chances de critique -> icône du Berserker (la durée
#      de la rage et de la fatigue en dépend), seulement pour le Berserker
#  Seulement les gains (valeur > 0), comme la Fée qui signale ce qui l'aide.
#
#  Godot : on ne touche pas à la scène du bouton (.tscn) ; on lui ajoute en
#  code des TextureRect, copiés sur le réglage de son AdditionalIcon.
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const ETHBK_ICONE_BERSERKER = preload("res://mods-unpacked/Ethinil-Berserker/content/characters/berserker/berserker_icon.png")
const ETHBK_ICONE_DEMON = preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_croc_1.png")
# Nom de nos icônes dans le bouton, pour les retrouver et les enlever
const ETHBK_ICONES_BOUTIQUE = preload("res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_icones.gd")
const ETHBK_GROUPE_ICONES = "ethbk_icone_boutique"


func set_shop_item(p_item_data: ItemParentData, p_wave_value: int = RunData.current_wave) -> void:
	.set_shop_item(p_item_data, p_wave_value)
	ethbk_maj_icones()


func ethbk_maj_icones() -> void:
	# On enlève celles de l'objet précédent (le même ShopItem sert à chaque
	# relance de la boutique)
	for ancienne in get_tree().get_nodes_in_group(ETHBK_GROUPE_ICONES):
		if _button.is_a_parent_of(ancienne):
			ancienne.get_parent().remove_child(ancienne)
			ancienne.queue_free()
	if item_data == null or not (item_data is ItemData):
		return
	# Règle commune (boutique, caisses, montée de niveau) :
	# content/ui/ethbk_icones.gd
	var icones = ETHBK_ICONES_BOUTIQUE.pour(item_data, player_index)
	var modele: TextureRect = _button.additional_icon
	for icone in icones:
		var r = TextureRect.new()
		r.texture = icone
		r.expand = modele.expand
		r.stretch_mode = modele.stretch_mode
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.rect_min_size.x = _button.gold_icon.rect_min_size.x
		r.add_to_group(ETHBK_GROUPE_ICONES)
		modele.get_parent().add_child(r)


# L'objet donne-t-il un bonus de cette stat ? (un de ses effets, valeur > 0)
func ethbk_donne(objet, cle: String) -> bool:
	for effet in objet.effects:
		if effet != null and effet.key == cle and effet.value > 0:
			return true
	return false
