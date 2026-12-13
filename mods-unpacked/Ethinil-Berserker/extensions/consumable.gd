extends "res://items/consumables/consumable.gd"

# =============================================================================
#  Fruits. Avec un Berserker dans la partie, les fruits (ceux des arbres ET
#  ceux que lâchent les ennemis : c'est le même consommable du jeu,
#  « consumable_fruit ») deviennent des cœurs maudits (dessin d'Ethinil,
#  content/zone/ethbk_fruit.png) : tous en solo, et en coop une part selon
#  le nombre de joueurs, tirée au hasard pour chaque fruit
#  (ethbk_commun.gd). Seule l'image change : le soin, le son et tout le
#  reste restent ceux du jeu.
#
#  Comment le jeu pose l'image : main.gd (spawn_consumable) appelle
#  consumable.set_texture(consumable_data.icon) à CHAQUE apparition, y
#  compris quand il réutilise un consommable de la réserve (pool). On
#  remplace donc l'image à ce moment-là, pas dans _ready.
#  Les autres consommables (caisses, fruits des DLC) ne sont pas touchés.
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
# Image du jeu -> notre version
const ETHBK_FRUITS = {
	"res://items/consumables/fruit/fruit.png": "res://mods-unpacked/Ethinil-Berserker/content/zone/ethbk_fruit.png",
	"res://items/consumables/fruit/fruit_jungle.png": "res://mods-unpacked/Ethinil-Berserker/content/zone/ethbk_fruit.png",
	# Caisses (28/11, dessins d'Ethinil), mêmes tailles que celles du jeu
	"res://items/consumables/item_box/item_box.png": "res://mods-unpacked/Ethinil-Berserker/content/zone/ethbk_caisse.png",
	"res://items/consumables/item_box/item_box_jungle.png": "res://mods-unpacked/Ethinil-Berserker/content/zone/ethbk_caisse.png",
	"res://items/consumables/legendary_item_box/legendary_item_box.png": "res://mods-unpacked/Ethinil-Berserker/content/zone/ethbk_caisse_legendaire.png",
	"res://items/consumables/legendary_item_box/legendary_item_box_jungle.png": "res://mods-unpacked/Ethinil-Berserker/content/zone/ethbk_caisse_legendaire.png",
}


func set_texture(texture: Resource) -> void:
	if texture != null:
		var chemin = ETHBK_FRUITS.get(texture.resource_path, "")
		if chemin != "" and ETHBK_COMMUN.tirer_ambiance():
			texture = load(chemin)
	.set_texture(texture)
