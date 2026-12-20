extends "res://entities/units/player/player.gd"

# =============================================================================
#  Joueur : s'il a le mecha 8R0-DR1LL, on lui ajoute le nœud qui le gère
#  (ethmc_mecha_noeud.gd), une fois que le jeu a posé ses armes et les
#  apparences de ses objets (fin de apply_items_effects).
# =============================================================================

const ETHMC_ID_PERSO = "character_ethmc_8r0_drill"
const ETHMC_NOEUD_MECHA = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_mecha_noeud.gd")
const ETHMC_PIECES_JOUEUR = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")


func apply_items_effects() -> void:
	.apply_items_effects()
	_ethmc_maj_radiocommande()
	if not ETHMC_PIECES_JOUEUR.a_le_mecha(player_index):
		return
	# Kit de départ (3 pièces mécas), une seule fois par partie : donné au
	# début de la 1re vague, donc utilisable dès la 1re boutique
	ETHMC_PIECES_JOUEUR.donner_kit(player_index)
	if has_node("EthmcMecha"):
		return
	var noeud = ETHMC_NOEUD_MECHA.new()
	noeud.name = "EthmcMecha"
	add_child(noeud)


# La radiocommande du Pilote (une apparence du perso, comme son casque) :
# visible seulement s'il porte au moins un Sparky. Le jeu crée un Sprite par
# apparence au début de chaque vague (dans _item_appearances) ; on cache
# celui de la radiocommande si aucun drone n'est équipé. Les armes ne
# changent qu'en boutique : vérifier au début de la vague suffit.
func _ethmc_maj_radiocommande() -> void:
	var avec_drone = false
	for arme in RunData.get_player_weapons_ref(player_index):
		if arme != null and arme.weapon_id == "weapon_ethmc_drone":
			avec_drone = true
			break
	for sprite in _item_appearances:
		if is_instance_valid(sprite) and sprite.texture != null \
				and sprite.texture.resource_path.ends_with("ethmc_radiocommande.png"):
			sprite.visible = avec_drone
