extends "res://entities/units/player/player.gd"

# =============================================================================
#  Joueur : si c'est 8R0-DR1LL, on lui ajoute le nœud qui gère le mecha
#  (ethmc_mecha_noeud.gd), une fois que le jeu a posé ses armes et les
#  apparences de ses objets (fin de apply_items_effects).
# =============================================================================

const ETHMC_ID_PERSO = "character_ethmc_8r0_drill"
const ETHMC_NOEUD_MECHA = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_mecha_noeud.gd")
const ETHMC_PIECES_JOUEUR = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")


func apply_items_effects() -> void:
	.apply_items_effects()
	var perso = RunData.get_player_character(player_index)
	if perso == null or perso.my_id != ETHMC_ID_PERSO:
		return
	# Kit de départ (3 pièces mécas), une seule fois par partie : donné au
	# début de la 1re vague, donc utilisable dès la 1re boutique
	ETHMC_PIECES_JOUEUR.donner_kit(player_index)
	if has_node("EthmcMecha"):
		return
	var noeud = ETHMC_NOEUD_MECHA.new()
	noeud.name = "EthmcMecha"
	add_child(noeud)
