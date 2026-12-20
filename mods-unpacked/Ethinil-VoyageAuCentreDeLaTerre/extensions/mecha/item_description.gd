extends "res://ui/menus/shop/item_description.gd"

# =============================================================================
#  Fiche d'un objet : l'EXCÈS DE TITANE (Primal Dread) dit « -25 % prix de
#  démontage ». Pour 8R0-DR1LL, il réduit AUSSI le surcoût d'« Installer »
#  (voir prix_installation dans ethmc_pieces.gd). On ajoute une ligne à sa
#  fiche pour que le joueur le sache, seulement si c'est 8R0-DR1LL qui la
#  regarde (les autres persos n'installent rien).
#
#  On laisse le jeu écrire la fiche (.set_item), puis on AJOUTE une ligne
#  du même modèle que les autres (effect_line, la scène d'une ligne d'effet).
#  (_generate_special_description_effects, elle, effacerait les autres.)
# =============================================================================

const ETHMC_PIECES_FICHE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")
const ETHMC_ID_TITANE = "item_titanium_excess"
const ETHMC_VERT = "#5ae65a"


func set_item(item_data: ItemParentData, player_index: int, item_count: = 1) -> void:
	.set_item(item_data, player_index, item_count)
	if not (item_data is ItemData) or item_data.my_id != ETHMC_ID_TITANE:
		return
	if not ETHMC_PIECES_FICHE.a_le_mecha(player_index):
		return
	# La valeur vient de l'effet « dismantle_price » de l'objet (-25)
	var valeur = 0
	for effet in item_data.effects:
		if effet.key == "dismantle_price":
			valeur = effet.value
	if valeur == 0:
		return
	var texte = tr("ETHMC_TITANE_INSTALLER").format(["[color=%s]%d %%[/color]" % [ETHMC_VERT, valeur]])
	var ligne = effect_line.instance()
	get_effects().add_child(ligne)
	ligne._display_special_text(texte, null, false)
	get_effects().visible = true
