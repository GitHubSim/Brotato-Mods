extends Node

# =============================================================================
#  Loup-garou : un personnage qui se transforme les nuits de pleine lune.
#
#  Dépend de la bibliothèque Transformations (voir manifest.json). Pour
#  l'instant : la BASE du perso (sa version humaine, ses armes de départ).
#  La transformation (la lune, la cinématique image par image, le
#  brouillard) viendra ensuite.
#
#  Préfixe « ethlg_ » pour tout ce qui est ajouté au jeu (ids, clés de
#  traduction, futures fonctions dans les extensions).
# =============================================================================

const MOD_ID = "Ethinil-LoupGarou"
const LOG_NAME = MOD_ID

var dir := ""

# Fiches des personnages, ajoutées à la FIN de la liste du jeu, dans cet ordre
const PERSOS = [
	"content/characters/loup_garou/loup_garou_data.tres",
]


func _init() -> void:
	dir = ModLoaderMod.get_unpacked_dir() + MOD_ID + "/"


func _ready() -> void:
	ModLoaderLog.info("Init", LOG_NAME)

	# Fichiers générés par Godot à partir de translations/lg.csv (au clic
	# sur « Édition » : Godot importe le CSV et crée ces deux fichiers)
	ModLoaderMod.add_translation(dir + "translations/lg.en.translation")
	ModLoaderMod.add_translation(dir + "translations/lg.fr.translation")

	# Même méthode que la Magical Girl : on range le perso avec les patates
	# du jeu de base (en mémoire seulement), puis on le déverrouille nous-mêmes
	# car ProgressData a fait sa tournée des persos AVANT les mods.
	var base = ItemService.base_game_item_set
	for i in PERSOS.size():
		var chemin = PERSOS[i]
		if not ResourceLoader.exists(dir + chemin):
			ModLoaderLog.warning("Fiche de personnage introuvable : " + chemin, LOG_NAME)
			continue
		var perso = load(dir + chemin)
		if not base.characters.has(perso):
			base.characters.push_back(perso)
		perso._generate_hashes()
		if perso.unlocked_by_default and not ProgressData.characters_unlocked.has(perso.my_id_hash):
			ProgressData.characters_unlocked.push_back(perso.my_id_hash)

	ItemService.invalidate_characters_cache()
	ModLoaderLog.info("Ready", LOG_NAME)
