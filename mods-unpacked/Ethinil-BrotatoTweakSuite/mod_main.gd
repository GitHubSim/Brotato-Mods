extends Node

# =============================================================================
#  Brotato Tweak Suite (BTS) : petites améliorations d'interface, en un seul mod.
#
#  Chaque amélioration est un MODULE, rangé dans son propre dossier, avec son
#  propre préfixe (rien n'est mélangé) :
#
#  - signature/       (préfixe ethsig_) : mise en forme des lignes de
#                     description : couleurs nommées [c=nom], vrai italique,
#                     [quote], [tr=CLE], [br], texte animé...
#                     Lit les palettes « signature_palette.tres » de chaque mod.
#  - compact_classes/ (préfixe ethcc_)  : les armes de plus de 3 classes ne
#                     font plus planter le jeu au survol (tableau compact).
#  - qol/             (préfixe ethqol_) : petits conforts qui changent un
#                     comportement du jeu (écran du perso : B = Retour aussi
#                     en coop ; « bas » ne fait plus le tour de la grille ;
#                     écran d'accueil : B = curseur sur Quitter).
#  - roster/          (préfixe ethro_)  : écran du perso : bouton « Brotato
#                     Vanilla » dans la barre des extensions (touche X), et
#                     case « Cacher grisés » : les persos des
#                     extensions décochées sont cachés au lieu d'être grisés.
#  - heraldry/        (préfixe ethhd_)  : écran du perso : cadre de chaque
#                     case à la couleur de son extension.
#
#  Ce fichier ne fait que brancher les modules. N'ajoute aucun contenu.
#  Remplace les anciens mods Ethinil-Signature et Ethinil-CompactClasses
#  (mêmes balises, mêmes préfixes, même méta « ethcc_armes_compactes » :
#  les mods qui s'en servaient n'ont eu qu'à changer leur dépendance et le
#  chemin du script de leur palette).
# =============================================================================

const MOD_ID = "Ethinil-BrotatoTweakSuite"
const LOG_NAME = MOD_ID

# --- Module Signature ---------------------------------------------------------
# Nom du fichier de palette cherché à la racine du dossier de chaque mod
const PALETTE_FILE = "signature_palette.tres"
# Où les couleurs sont rangées une fois chargées (lues par l'extension)
const META_COLORS = "ethsig_colors"


func _init() -> void:
	var dir = ModLoaderMod.get_unpacked_dir() + MOD_ID + "/"

	# Module Signature : une seule extension, la ligne de description
	ModLoaderMod.install_script_extension(dir + "signature/extensions/effect_line.gd")

	# Module Compact Classes : le panneau des classes (au survol d'une arme)
	ModLoaderMod.install_script_extension(dir + "compact_classes/extensions/synergy_container.gd")
	# ... et « Multiclasse » sous le nom d'une arme de plus de 3 classes
	ModLoaderMod.install_script_extension(dir + "compact_classes/extensions/item_description.gd")

	# Module QOL : écran du perso (B = Retour en coop, grille sans tour vers le bas)
	ModLoaderMod.install_script_extension(dir + "qol/extensions/character_selection.gd")
	# Module QOL : écran d'accueil (B = curseur sur Quitter)
	ModLoaderMod.install_script_extension(dir + "qol/extensions/main_menu.gd")

	# Module Roster : bouton Vanilla dans la barre X, case « Masquer » et
	# persos cachés sur l'écran du perso
	ModLoaderMod.install_script_extension(dir + "roster/extensions/item_set_bar.gd")
	ModLoaderMod.install_script_extension(dir + "roster/extensions/character_selection.gd")
	# Module Heraldry : cadre de la couleur de l'extension sur chaque case
	ModLoaderMod.install_script_extension(dir + "heraldry/extensions/character_selection.gd")
	# Textes du module Roster (fichiers .translation créés par Godot depuis ethro.csv)
	ModLoaderMod.add_translation(dir + "roster/translations/ethro.en.translation")
	ModLoaderMod.add_translation(dir + "roster/translations/ethro.fr.translation")


func _ready() -> void:
	ethsig_charger_palettes()
	ModLoaderLog.info("Ready", LOG_NAME)


# Module Signature : lit la palette de BTS, puis celle de chaque mod chargé
# qui en a une (à la racine de son dossier).
func ethsig_charger_palettes() -> void:
	var couleurs = {}
	var dossier = ModLoaderMod.get_unpacked_dir()
	var ids = [MOD_ID]
	for id in ModLoaderMod.get_mod_data_all().keys():
		if id != MOD_ID:
			ids.append(id)
	for id in ids:
		var chemin = dossier + id + "/" + PALETTE_FILE
		if not ResourceLoader.exists(chemin):
			continue
		var palette = load(chemin)
		if palette == null or not ("colors" in palette):
			ModLoaderLog.warning("Palette illisible : " + chemin, LOG_NAME)
			continue
		var nb = 0
		for nom in palette.colors:
			var couleur = palette.colors[nom]
			if couleur is Color:
				couleurs[str(nom)] = couleur
				nb += 1
		ModLoaderLog.info("Palette de %s : %d couleur(s)" % [id, nb], LOG_NAME)
	Engine.set_meta(META_COLORS, couleurs)
