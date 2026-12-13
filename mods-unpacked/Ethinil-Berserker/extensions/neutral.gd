extends "res://entities/units/neutral/neutral.gd"

# =============================================================================
#  Arbres. Avec un Berserker dans la partie, les arbres deviennent des
#  arbres corrompus aux éclats rouges (dessin d'Ethinil,
#  content/zone/ethbk_tree.png) : tous en solo, et en coop une part selon le
#  nombre de joueurs, tirée au hasard pour chaque arbre (ethbk_commun.gd).
#  Arbres d'autres zones : inchangés.
#
#  init() à la création, respawn() quand le jeu réutilise l'arbre : on
#  retire au sort à chaque fois, en repartant de l'image du jeu (gardée de
#  côté la 1re fois), sinon un arbre réutilisé resterait corrompu.
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
# Image du jeu -> notre version
const ETHBK_ARBRES = {
	"res://entities/units/neutral/tree.png": "res://mods-unpacked/Ethinil-Berserker/content/zone/ethbk_tree.png",
	"res://entities/units/neutral/tree_jungle.png": "res://mods-unpacked/Ethinil-Berserker/content/zone/ethbk_tree.png",
}

var ethbk_image_jeu = null


func init(zone_min_pos: Vector2, zone_max_pos: Vector2, players_ref: Array = [], entity_spawner_ref = null) -> void:
	.init(zone_min_pos, zone_max_pos, players_ref, entity_spawner_ref)
	ethbk_teinter()


func respawn() -> void:
	.respawn()
	ethbk_teinter()


func ethbk_teinter() -> void:
	var sprite = get_node_or_null("Animation/Sprite")
	if sprite == null or sprite.texture == null:
		return
	if ethbk_image_jeu == null:
		ethbk_image_jeu = sprite.texture
	var chemin = ETHBK_ARBRES.get(ethbk_image_jeu.resource_path, "")
	if chemin != "" and ETHBK_COMMUN.tirer_ambiance():
		sprite.texture = load(chemin)
	else:
		sprite.texture = ethbk_image_jeu
