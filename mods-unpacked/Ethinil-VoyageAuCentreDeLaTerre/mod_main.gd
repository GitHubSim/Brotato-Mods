extends Node

# Voyage au Centre de la Terre : deux personnages, le Mineur et le Pilote
# (ex-« 8R0-DR1LL », mod « Ethinil-Mecha » intégré le 12/12/2026 ; depuis le
# 17/12, 8R0-DR1LL est la quête épique du Pilote : réparer le mecha), leurs
# armes (Pioche ; Sparky, le Drone et la MK-Gun du mecha), des objets (Casque
# de chantier, Lampe frontale, Piston) et la classe d'armes Fructueuse.
# En chantier (publiés tels quels) : le Commandant et la Radio tactique, et
# les interludes (content/interludes/, pas encore branchés).
#
# Dépendances (manifest.json) : Brotato Tweak Suite (module Signature pour les
# couleurs des descriptions, module Compact Classes pour le panneau des classes
# des armes du mecha) et Quests (quêtes « 8R0-DR1LL » et « Chasseur de
# ferraille » du Pilote).
#
# Préfixes : vacdlt_ pour le Mineur et le reste du mod, ethmc_ pour tout ce
# qui concerne 8R0-DR1LL (gardé tel quel lors de l'intégration).

const MOD_ID = "Ethinil-VoyageAuCentreDeLaTerre"
const LOG_NAME = MOD_ID

var dir := ""

# Identifiants des DLC tels que le jeu les nomme (voir ProgressData.dlc_ids)
const DLC_REQUIS = ["abyssal_terrors", "primal_dread"]

# --- 8R0-DR1LL ---------------------------------------------------------------
# Le personnage, ses armes (Sparky, MK-Gun MK1 à MK4) et le Piston sont rangés
# dans l'item set de VACDLT (content/vacdlt_item_set.tres) : ils s'activent et
# se désactivent avec l'extension. Ici, on s'assure seulement qu'ils sont
# débloqués (ProgressData a fait sa tournée avant le chargement des mods).
const ETHMC_PERSOS = [
	"content/characters/8r0_drill/ethmc_8r0_drill_data.tres",
]
const ETHMC_OBJETS = [
	"content/items/piston/ethmc_piston_data.tres",
]
const ETHMC_ARMES = [
	# Sparky, le petit flingue laser de la quête 8R0-DR1LL
	"content/weapons/flingue_laser/1/ethmc_flingue_laser_data.tres",
	"content/weapons/laser_mecha/ethmc_laser_1_data.tres",
	"content/weapons/laser_mecha/ethmc_laser_2_data.tres",
	"content/weapons/laser_mecha/ethmc_laser_3_data.tres",
	"content/weapons/laser_mecha/ethmc_laser_4_data.tres",
	# Le Contrôleur de drone, l'arme du Pilote (lot 3)
	"content/weapons/drone_sparky/ethmc_drone_1_data.tres",
	"content/weapons/drone_sparky/ethmc_drone_2_data.tres",
	"content/weapons/drone_sparky/ethmc_drone_3_data.tres",
	"content/weapons/drone_sparky/ethmc_drone_4_data.tres",
]
# La quête « Chasseur de ferraille » (une fiche ethq_quete.gd du mod Quests) :
# éliminer 100 ennemis mécas = 4 pièces mécas
const ETHMC_QUETES = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")
const ETHMC_QUETE_DROIDES = "content/quete_droides/ethmc_quete_droides_data.tres"
# La quête 8R0-DR1LL : réparer le mecha (quête prévue pour le Pilote,
# ouverte à tous les persos qui peuvent porter une arme à distance)
const ETHMC_QUETE_MECHA = "content/quete_mecha/ethmc_quete_mecha_data.tres"
# Le défi du Pilote : gagner une partie avec lui débloque Sparky pour
# tout le monde (récompense « arme », comme l'Épée vorpale du jeu)
const ETHMC_DEFI_PILOTE = "content/characters/8r0_drill/ethmc_chal_pilote.tres"
# Extensions de script de 8R0-DR1LL (dossier extensions/mecha/)
const ETHMC_EXTENSIONS = [
	# Écran du choix de l'arme : Sparky toujours choisissable
	"weapon_selection.gd",
	# Grand panneau du perso : la grande image au lieu de la patate
	"character_panel_ui.gd",
	# Combat : le nœud du mecha (stades MK1 à MK4) posé sur le joueur
	"player.gd",
	# Boutique : le bouton « Installer (pièce) »
	"shop_item.gd",
	# Boutique et caisses : l'icône de la pièce sur les objets installables
	"item_service.gd",
	# Caisses : « Installer » en payant seulement le surcoût
	"upgrades_ui_player_container.gd",
	# Fenêtre d'une arme : la MK-Gun ni recyclable ni combinable
	# (la fenêtre coop hérite de celle-ci)
	"item_popup.gd",
	# Boutique : le bouton « 8R0-DR1LL » qui ouvre la fenêtre du mecha
	"shop.gd",
	# Inventaire : les objets installés vont dans les 6 tas de ferraille
	"player_gear_container.gd",
	# Écran de fin de partie (solo, puis coop) : les tas de ferraille aussi
	"end_run.gd",
	"coop_end_run.gd",
	# COOP : boutique coop (Installer / Démonter) et fenêtre de l'objet survolé
	"coop_shop.gd",
	"coop_item_popup.gd",
	# Quête 8R0-DR1LL : les objets installés ne comptent pas pour « par
	# objet commun / légendaire / différent / en double » (Roi, Rénégat…)
	"run_data.gd",
	# Fiche de l'Excès de titane : il réduit aussi le surcoût d'Installer
	"item_description.gd",
]


# _init() est appelé par ModLoader pendant le chargement des mods, AVANT qu'il
# applique les extensions de script. Les extensions doivent donc être
# déclarées ici : dans _ready() ce serait trop tard, elles seraient ignorées.
func _init() -> void:
	dir = ModLoaderMod.get_unpacked_dir() + MOD_ID + "/"

	# Mineur : remplace les arbres par des rochers
	ModLoaderMod.install_script_extension(dir + "extensions/global/entity_spawner.gd")
	# Filon : la Pioche fait tomber le matériau (content/weapons/pioche/pioche.gd),
	# cette extension en fait une pépite d'or
	ModLoaderMod.install_script_extension(dir + "extensions/items/materials/gold.gd")
	# Lampe frontale : un cône de lumière devant soi dans le brouillard
	ModLoaderMod.install_script_extension(dir + "extensions/visual_effects/fog_viewport.gd")
	# 8R0-DR1LL : toutes ses extensions (voir la liste ETHMC_EXTENSIONS)
	for fichier in ETHMC_EXTENSIONS:
		ModLoaderMod.install_script_extension(dir + "extensions/mecha/" + fichier)


func _ready() -> void:
	ModLoaderLog.info("Init", LOG_NAME)

	# Sans les deux DLC, on n'ajoute rien : le mod reste « chargé » mais vide,
	# au lieu de faire planter le jeu en cherchant des fichiers absents.
	var manquants = _dlc_manquants()
	if not manquants.empty():
		ModLoaderLog.warning("DLC manquant(s) : %s. Le mod est désactivé." % str(manquants), LOG_NAME)
		return

	# Fait connaître nos types d'effets (Perce-armure, Filon, Cône) au jeu (pour qu'il sache le
	# recréer quand il recharge une partie sauvegardée avec une pioche)
	for chemin in ["content/effects/effet_minage.gd", "content/effects/effet_filon.gd", "content/effects/effet_cone_lumiere.gd"]:
		var effet = load(dir + chemin)
		if not ItemService.effects.has(effet):
			ItemService.effects.append(effet)

	# Perce-armure (Pioche) : un « comportement d'ennemi » qui retire l'armure
	# le temps d'un coup perce-armure. Le jeu le pose sur chaque ennemi qui
	# apparaît, si un joueur a une arme Perce-armure.
	var perce_armure = load(dir + "content/effects/perce_armure/vacdlt_perce_armure_behavior_data.tres")
	if not EffectBehaviorService.enemy_effect_behaviors.has(perce_armure):
		EffectBehaviorService.enemy_effect_behaviors.append(perce_armure)

	# Classe d'armes « Fructueuse » : le jeu ne connaît que les classes rangées
	# dans ItemService.sets (il y cherche le bonus à appliquer selon le nombre
	# d'armes). Sans ça, une arme Fructueuse ferait planter le calcul.
	var fructueuse = load(dir + "content/classes/fructueuse/vacdlt_fructueuse_set_data.tres")
	fructueuse._generate_hashes()
	if not ItemService.sets.has(fructueuse):
		ItemService.sets.append(fructueuse)

	ModLoaderMod.add_translation(dir + "translations/vacdlt.en.translation")
	ModLoaderMod.add_translation(dir + "translations/vacdlt.fr.translation")
	ModLoaderMod.add_translation(dir + "translations/ethmc.en.translation")
	ModLoaderMod.add_translation(dir + "translations/ethmc.fr.translation")

	_ethmc_preparer()
	# Ajoute notre extension à la liste des extensions du jeu (comme un DLC)
	var update_data = load(dir + "content/vacdlt_update.tres")
	if not ItemService.update_data_list.has(update_data):
		ItemService.update_data_list.append(update_data)

	# Demande au jeu de reconstruire ses listes la prochaine fois qu'on les lit
	ItemService.invalidate_items_cache()
	ItemService.invalidate_weapons_cache()
	ItemService.invalidate_characters_cache()

	# Menu des extensions (codex / écran titre) : la liste de gauche ne suit
	# pas le focus de la manette. On surveille l'arrivée des nœuds dans l'arbre
	# de scène pour corriger la liste dès que le menu apparaît.
	get_tree().connect("node_added", self, "_on_node_added")

	ModLoaderLog.info("Ready", LOG_NAME)


# Demande directement à la plateforme (Steam, GOG…) si les DLC sont possédés.
# On ne passe pas par ProgressData : à ce moment-là, il n'a pas encore fait sa
# propre vérification (il est chargé après ModLoader).
func _dlc_manquants() -> Array:
	var manquants = []
	for dlc_id in DLC_REQUIS:
		if not Platform.is_dlc_owned(dlc_id):
			manquants.append(dlc_id)
	return manquants


# Appelé pour CHAQUE nœud qui entre dans l'arbre de scène : on garde le test
# très court. « left_layout » est la liste déroulante (ScrollContainer) des
# extensions dans res://ui/menus/pages/menu_item_sets.tscn. Le jeu oublie d'y
# cocher « Follow Focus » (la liste de droite l'a) : avec notre extension en
# 5e position, la liste dépasse l'écran et ne défile pas à la manette.
func _on_node_added(node: Node) -> void:
	if node.name == "left_layout" and node is ScrollContainer and node.has_node("UpdateEntryContainer"):
		node.follow_focus = true


# 8R0-DR1LL : quête, panneau compact des classes, déblocages.
func _ethmc_preparer() -> void:
	# La quête : l'écran du choix des quêtes (mod Quests) la trouvera
	ETHMC_QUETES.ajouter_quete(dir + ETHMC_QUETE_DROIDES)
	ETHMC_QUETES.ajouter_quete(dir + ETHMC_QUETE_MECHA)

	# Panneau des classes des armes du mecha (Outil, Précis, Lourd) : le
	# tableau compact du module Compact Classes de Brotato Tweak Suite (une ligne par classe, le
	# bonus actif seulement), plus lisible que les 3 cases du jeu
	var compactes = Engine.get_meta("ethcc_armes_compactes") if Engine.has_meta("ethcc_armes_compactes") else []
	for id in ["weapon_ethmc_sparky", "weapon_ethmc_laser", "weapon_ethmc_drone"]:
		if not compactes.has(id):
			compactes.append(id)
	Engine.set_meta("ethcc_armes_compactes", compactes)

	# Armes, objets et perso : déjà rangés dans l'item set de VACDLT ; on
	# calcule leurs identifiants et on débloque ce qui doit l'être.
	for chemin in ETHMC_ARMES:
		var arme = _ethmc_charger(chemin)
		if arme != null:
			arme._generate_hashes()
	for chemin in ETHMC_OBJETS:
		var objet = _ethmc_charger(chemin)
		if objet == null:
			continue
		objet._generate_hashes()
		if objet.unlocked_by_default and not ProgressData.items_unlocked.has(objet.my_id_hash):
			ProgressData.items_unlocked.push_back(objet.my_id_hash)
	_ethmc_defi_pilote()

	for chemin in ETHMC_PERSOS:
		var perso = _ethmc_charger(chemin)
		if perso == null:
			continue
		perso._generate_hashes()
		if perso.unlocked_by_default and not ProgressData.characters_unlocked.has(perso.my_id_hash):
			ProgressData.characters_unlocked.push_back(perso.my_id_hash)


# Défi « Gagner une partie avec le Pilote » → Sparky débloqué pour tous.
# Le jeu range ses défis dans ChallengeService.challenges au démarrage,
# AVANT que les mods soient chargés : on ajoute donc le nôtre à la main,
# avec son identifiant (hash), exactement comme le jeu le fait pour les siens.
# À la victoire, le jeu cherche le défi « chal_ » + nom du perso sans
# « character_ » : CHARACTER_ETHMC_PILOTE → chal_ethmc_pilote.
func _ethmc_defi_pilote() -> void:
	var defi = _ethmc_charger(ETHMC_DEFI_PILOTE)
	if defi == null:
		return
	defi.my_id_hash = Keys.generate_hash(defi.my_id)
	ChallengeService.hash_to_id[defi.my_id_hash] = defi.my_id
	var deja_la = false
	for chal in ChallengeService.challenges:
		if chal.my_id == defi.my_id:
			deja_la = true
	if not deja_la:
		ChallengeService.challenges.append(defi)

	# Le Contrôleur de drone (lot 3) : verrouillé tant que le défi n'est pas réussi
	# (le Pilote, lui, l'a toujours : voir extensions/mecha/weapon_selection.gd).
	var drone = Keys.generate_hash("weapon_ethmc_drone")
	if ChallengeService.is_challenge_completed(defi.my_id_hash):
		if not ProgressData.weapons_unlocked.has(drone):
			ProgressData.weapons_unlocked.push_back(drone)
	elif not ProgressData.is_unlock_all_save():
		ProgressData.weapons_unlocked.erase(drone)


func _ethmc_charger(chemin: String) -> Resource:
	if not ResourceLoader.exists(dir + chemin):
		ModLoaderLog.warning("Fichier introuvable : " + chemin, LOG_NAME)
		return null
	return load(dir + chemin)
