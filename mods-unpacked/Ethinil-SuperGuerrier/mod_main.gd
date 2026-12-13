extends Node

# =============================================================================
#  Super Guerrier : personnage qui se transforme (en cours de conception).
#  Transformation qui monte en PALIERS (niveau 1, 2...) : c'est lui qui servira à créer les transformations enchaînées dans Transformations. Aura dorée, cheveux dressés.
#
#  Dépend de la bibliothèque Transformations et du mini-mod Compact Classes
#  (voir manifest.json). Pour l'instant : la BASE du perso, sans
#  transformation.
#
#  Préfixe « ethsg_ » pour tout ce qui est ajouté au jeu (ids, clés de
#  traduction, futures fonctions dans les extensions).
# =============================================================================

const MOD_ID = "Ethinil-SuperGuerrier"
const LOG_NAME = MOD_ID

var dir := ""

# Fiches des personnages, ajoutées à la FIN de la liste du jeu, dans cet ordre
const PERSOS = [
	"content/characters/super_guerrier/super_guerrier_data.tres",
]


func _init() -> void:
	dir = ModLoaderMod.get_unpacked_dir() + MOD_ID + "/"
	# Écran du choix de l'arme : nos armes de départ toujours choisissables
	# (même verrouillées dans la sauvegarde du joueur)
	ModLoaderMod.install_script_extension(dir + "extensions/weapon_selection.gd")
	# Combat : la Téléportation éclair (un nœud par joueur à chaque vague)
	ModLoaderMod.install_script_extension(dir + "extensions/main.gd")
	# Boutique : son arme favorite (Poing de puissance) sort plus souvent
	ModLoaderMod.install_script_extension(dir + "extensions/item_service.gd")


func _ready() -> void:
	ModLoaderLog.info("Init", LOG_NAME)

	# Fichiers générés par Godot à partir de translations/sg.csv (au clic
	# sur « Édition » : Godot importe le CSV et crée ces deux fichiers)
	ModLoaderMod.add_translation(dir + "translations/sg.en.translation")
	ModLoaderMod.add_translation(dir + "translations/sg.fr.translation")

	# Nos scripts d'effets, à faire connaître au jeu : quand il recharge une
	# partie sauvegardée, il retrouve chaque effet grâce à son get_id()
	var effet_teleportation = load(dir + "content/teleportation/ethsg_effet_teleportation.gd")
	if not ItemService.effects.has(effet_teleportation):
		ItemService.effects.append(effet_teleportation)
	var effet_arme_favorite = load(dir + "content/boutique/ethsg_effet_arme_favorite.gd")
	if not ItemService.effects.has(effet_arme_favorite):
		ItemService.effects.append(effet_arme_favorite)

	# Même méthode que la Magical Girl et le Loup-garou : on range le perso avec les patates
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
