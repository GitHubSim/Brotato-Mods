extends "res://global/entity_spawner.gd"

# =============================================================================
#  Extension de script (ModLoader) de res://global/entity_spawner.gd
#
#  On ne modifie PAS le fichier du jeu : ce script « hérite » de lui (extends)
#  et ne réécrit qu'une seule fonction. ModLoader branche ensuite cette version
#  à la place de l'originale. Si un autre mod étend aussi ce fichier, les
#  extensions s'enchaînent (la sienne hérite de la nôtre ou l'inverse), d'où
#  l'appel à « .spawn_entity_birth(request) » à la fin : on laisse toujours la
#  suite de la chaîne (et le jeu) faire son travail.
#
#  Mécanique : si au moins un joueur joue le Mineur, chaque arbre qui va
#  apparaître est remplacé par un rocher.
# =============================================================================

# Préfixe « VACDLT_ » / « _vacdlt_ » partout : un autre mod pourrait ajouter une
# fonction ou une constante du même nom dans la même chaîne d'extensions.
const VACDLT_ROCHER_PATH = "res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/entities/rocher/rocher.tscn"
const VACDLT_MINEUR_ID = "character_vacdlt_mineur"
const VACDLT_ARBRES = [
	"res://entities/units/neutral/tree.tscn",         # arbre normal
	"res://entities/units/neutral/tree_jungle.tscn",  # arbre de la jungle (Primal Dread)
]

# Chargé au premier besoin (et pas avec preload) : comme ça, si la scène
# n'existe pas encore, le jeu ne plante pas au démarrage.
var _vacdlt_rocher_scene: PackedScene = null


# Fonction du jeu appelée juste avant qu'une entité apparaisse (la petite croix
# au sol). C'est le dernier moment où on peut encore changer QUOI va apparaître.
func spawn_entity_birth(request: SpawnRequest) -> void:
	if _vacdlt_doit_remplacer(request):
		request.scene = _vacdlt_get_rocher_scene()
	.spawn_entity_birth(request)


func _vacdlt_doit_remplacer(request: SpawnRequest) -> bool:
	if request.type != EntityType.NEUTRAL:
		return false
	if request.scene == null or not VACDLT_ARBRES.has(request.scene.resource_path):
		return false
	if _vacdlt_get_rocher_scene() == null:
		return false
	return _vacdlt_un_mineur_joue()


func _vacdlt_un_mineur_joue() -> bool:
	for player_index in RunData.get_player_count():
		var character = RunData.get_player_character(player_index)
		if character != null and character.my_id == VACDLT_MINEUR_ID:
			return true
	return false


func _vacdlt_get_rocher_scene() -> PackedScene:
	if _vacdlt_rocher_scene == null and ResourceLoader.exists(VACDLT_ROCHER_PATH):
		_vacdlt_rocher_scene = load(VACDLT_ROCHER_PATH)
	return _vacdlt_rocher_scene
