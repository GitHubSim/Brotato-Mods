extends Node

# =============================================================================
#  Ethinil-Interlude : une BIBLIOTHÈQUE pour moddeurs.
#
#  Elle joue un moment spécial (un « interlude ») juste avant une vague
#  choisie. Elle n'ajoute aucun contenu : les autres mods lui donnent leurs
#  interludes avec une ligne (voir content/ethin.gd et LISEZMOI.md).
#
#  Préfixe « ethin_ » pour tout ce qui est ajouté au jeu.
# =============================================================================

const MOD_ID = "Ethinil-Interlude"
const LOG_NAME = MOD_ID

const ETHIN = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")

# Les interludes d'exemple (avant la vague 2) : SEULEMENT quand on lance le
# jeu depuis l'éditeur Godot, jamais chez les joueurs. Au choix :
#   ""        : aucun (pour tester les autres mods tranquillement)
#   "intro"   : une intro de vague (fondu, caméra, cinématique, dialogue)
#   "jouable" : une vague bonus (puzzle de lumière, boss, gemme à ramasser)
#   "tout"    : les deux à la suite
const EXEMPLE_DANS_L_EDITEUR = ""
const EXEMPLES = {
	"intro": "exemple/ethin_exemple_intro.tres",
	"jouable": "exemple/ethin_exemple_jouable.tres",
	"tout": "exemple/ethin_exemple.tres",
}

var dir := ""


# _init() : AVANT que le Mod Loader applique les extensions de script.
func _init() -> void:
	dir = ModLoaderMod.get_unpacked_dir() + MOD_ID + "/"
	# La scène de combat : on y retient la vague le temps de l'interlude
	ModLoaderMod.install_script_extension(dir + "extensions/main.gd")
	# Le joueur : l'étape « marche » le fait avancer tout seul
	ModLoaderMod.install_script_extension(dir + "extensions/player.gd")


func _ready() -> void:
	ModLoaderLog.info("Init", LOG_NAME)
	# Fichiers générés par Godot à partir de translations/ethin.csv, à
	# l'ouverture de l'éditeur : ajoutés seulement s'ils existent déjà
	for langue in ["en", "fr"]:
		var chemin = dir + "translations/ethin." + langue + ".translation"
		if ResourceLoader.exists(chemin):
			ModLoaderMod.add_translation(chemin)
	if EXEMPLES.has(EXEMPLE_DANS_L_EDITEUR) and OS.has_feature("editor"):
		ETHIN.ajouter_interlude(dir + EXEMPLES[EXEMPLE_DANS_L_EDITEUR])
	ModLoaderLog.info("Ready", LOG_NAME)
