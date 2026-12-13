extends Node

# =============================================================================
#  Transformations : une BIBLIOTHÈQUE pour moddeurs.
#
#  Ce mod n'ajoute aucun personnage. Il fournit un « moteur » qui permet à
#  n'importe quelle patate de se transformer pendant une vague. Un autre mod
#  (Magical Girl, Loup-garou…) s'en sert ainsi :
#    1. dans son manifest.json : "dependencies": ["Ethinil-Transformations"]
#       (le Mod Loader charge alors Transformations AVANT lui, et refuse de
#       le lancer si Transformations est absent) ;
#    2. il pose un effet « Transformation » (ethtr_effet_transformation.gd,
#       ou un script qui en hérite) dans les Effects de son personnage ;
#    3. il règle cet effet dans l'Inspecteur : déclencheur, retour à la
#       normale, cinématique…
#
#  Préfixe « ethtr_ » partout (fonctions, variables, ids) : les extensions de
#  main.gd de TOUS les mods sont empilées sur le même objet, deux fonctions de
#  même nom s'écraseraient sans prévenir.
# =============================================================================

const MOD_ID = "Ethinil-Transformations"
const LOG_NAME = MOD_ID

var dir := ""

# Scripts d'effets à faire connaître au jeu (pour recharger une partie)
const EFFETS = [
	"content/ethtr_effet_transformation.gd",
	"content/ethtr_effet_texte.gd",
	"content/ethtr_effet_affichage.gd",
	"content/ethtr_effet_bannir.gd",
]


# _init() : AVANT que le Mod Loader applique les extensions de script.
func _init() -> void:
	dir = ModLoaderMod.get_unpacked_dir() + MOD_ID + "/"
	# Le moteur : reprend le début de vague, la mi-vague et la fin de vague
	ModLoaderMod.install_script_extension(dir + "extensions/main.gd")
	# Les armes bannies (effet « Bannir ») : retirées de la boutique
	ModLoaderMod.install_script_extension(dir + "extensions/item_service.gd")
	# (Le panneau des classes compact est maintenant le module Compact Classes
	# de Ethinil-BrotatoTweakSuite, dont Transformations dépend : voir manifest.json)
	# Le brouillard de guerre gardé caché, pour l'effet de forme Brouillard
	ModLoaderMod.install_script_extension(dir + "extensions/fog_viewport.gd")
	# Les consommables refusés (effet de forme « Refus de consommables »)
	ModLoaderMod.install_script_extension(dir + "extensions/run_data.gd")
	# Les arbres abattus (événement « arbre » des déclencheurs)
	ModLoaderMod.install_script_extension(dir + "extensions/neutral.gd")
	# Le bouton « Échanger » des armes en boutique (case « Allow Weapon Swap »
	# de l'effet de forme Fusion)
	ModLoaderMod.install_script_extension(dir + "extensions/item_popup.gd")
	# Les consommables refusés ne sont plus attirés vers la patate
	ModLoaderMod.install_script_extension(dir + "extensions/player.gd")


func _ready() -> void:
	ModLoaderLog.info("Init", LOG_NAME)
	# Fichiers générés par Godot à partir de translations/ethtr.csv (à
	# l'ouverture de l'éditeur) : on ne les ajoute que s'ils existent déjà
	for langue in ["en", "fr"]:
		var chemin_trad = dir + "translations/ethtr." + langue + ".translation"
		if ResourceLoader.exists(chemin_trad):
			ModLoaderMod.add_translation(chemin_trad)
	for chemin in EFFETS:
		var effet = load(dir + chemin)
		if not ItemService.effects.has(effet):
			ItemService.effects.append(effet)
	ModLoaderLog.info("Ready", LOG_NAME)
