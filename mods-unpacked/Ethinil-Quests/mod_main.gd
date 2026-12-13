extends Node

# =============================================================================
#  Ethinil-Quests : des QUÊTES à choisir après le perso (un objectif, une
#  récompense). Un cadre, comme Transformations : les autres mods peuvent
#  ajouter leurs quêtes (ex. la hache-démon du Berserker).
#
#  Une quête = un objet du jeu (content/ethq_quete.gd) : on la range avec
#  les objets du jeu de base, « Can Be Looted » décoché (jamais en
#  boutique ni en caisse). L'écran du choix la retrouve là.
#
#  Pour ajouter une quête depuis un autre mod : content/ethq.gd et
#  LISEZMOI.md.
#
#  Préfixe « ethq_ » pour tout ce qui est ajouté au jeu.
# =============================================================================

const MOD_ID = "Ethinil-Quests"
const LOG_NAME = MOD_ID

var dir := ""

const ETHQ = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")

# Les 3 quêtes d'exemple, dans l'ordre de l'écran (après « Aucune quête »)
const QUETES = [
	"content/quetes/chasseur/ethq_chasseur_data.tres",
	"content/quetes/cueillette/ethq_cueillette_data.tres",
	"content/quetes/intouchable/ethq_intouchable_data.tres",
]


func _init() -> void:
	dir = ModLoaderMod.get_unpacked_dir() + MOD_ID + "/"
	# Choix du perso : on passe par le choix de la quête avant la suite
	ModLoaderMod.install_script_extension(dir + "extensions/character_selection.gd")
	# Choix de l'arme : Retour ramène au choix de la quête ; les joueurs dont
	# la quête impose l'arme sont « prêts » d'office
	ModLoaderMod.install_script_extension(dir + "extensions/weapon_selection.gd")
	# Panneau du perso (choix de l'arme, du Danger) : la quête et ce qu'elle
	# donne au départ, à survoler
	ModLoaderMod.install_script_extension(dir + "extensions/character_panel_ui.gd")
	# Choix du Danger : Retour garde la quête
	ModLoaderMod.install_script_extension(dir + "extensions/difficulty_selection.gd")
	# Combat : ennemis tués, vague sans dégâts
	ModLoaderMod.install_script_extension(dir + "extensions/main.gd")
	# Arbres abattus (et par qui)
	ModLoaderMod.install_script_extension(dir + "extensions/neutral.gd")
	# « Recommencer » : la quête est redonnée
	ModLoaderMod.install_script_extension(dir + "extensions/run_data.gd")
	# Fiche d'une quête : « Quête » sous le nom, ou « Cette quête n'est pas
	# disponible pour ce personnage » (carte grisée)
	ModLoaderMod.install_script_extension(dir + "extensions/item_description.gd")
	# Quêtes intouchables : jamais mutées (Primal Dread) ni maudites
	# (Abyssal Terrors)
	ModLoaderMod.install_script_extension(dir + "extensions/item_service.gd")


func _ready() -> void:
	ModLoaderLog.info("Init", LOG_NAME)
	# Fichiers générés par Godot à partir de translations/quests.csv (Édition)
	ModLoaderMod.add_translation(dir + "translations/quests.en.translation")
	ModLoaderMod.add_translation(dir + "translations/quests.fr.translation")

	# Les 3 quêtes d'exemple, par la même fonction que les autres mods
	# (content/ethq.gd)
	for chemin in QUETES:
		ETHQ.ajouter_quete(dir + chemin)
	ModLoaderLog.info("Ready", LOG_NAME)
