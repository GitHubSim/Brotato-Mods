extends Node

# =============================================================================
#  Berserker : un personnage (la rage, la fatigue, Folie et Cicatrice) ET
#  une quête, « Hache-démon » (la Faucheuse d'âmes maudite, ses âmes, sa
#  morsure, sa dette, son évolution), que n'importe quelle patate peut
#  prendre (lot B, 28/11).
#
#  Dépend de Transformations (rage et fatigue), Brotato Tweak Suite (couleurs
#  des textes, panneau des classes), Quests (la quête) et Interlude (l'intro
#  de la quête et le filtre rouge) : voir manifest.json.
#
#  Préfixe « ethbk_ » pour tout ce qui est ajouté au jeu (ids, clés de
#  traduction, futures fonctions dans les extensions).
# =============================================================================

const MOD_ID = "Ethinil-Berserker"
const LOG_NAME = MOD_ID

var dir := ""

const ETHBK_QUETES = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")

# La quête de la hache-démon (une fiche ethq_quete.gd, voir le mod Quests)
const QUETE_HACHE = "content/quete_hache/ethbk_quete_hache_data.tres"

# Fiches des personnages, ajoutées à la FIN de la liste du jeu, dans cet ordre
const PERSOS = [
	"content/characters/berserker/berserker_data.tres",
]

# Le Soulreaver : une fiche par stade (1 à 5). « Can Be Looted » est décoché
# dans chaque fiche : la hache n'apparaît JAMAIS dans la boutique (ni pour le
# Berserker, ni pour les autres persos). Elle n'évolue que par sa propre
# évolution (à venir, dans la boutique du Berserker).
# Objets du mod, pour TOUTES les patates (boutique et caisses)
const OBJETS = [
	"content/items/medaillon_maudit/ethbk_medaillon_maudit_data.tres",
]

const ARMES = [
	"content/weapons/soulreaver/1/ethbk_soulreaver_1_data.tres",
	"content/weapons/soulreaver/2/ethbk_soulreaver_2_data.tres",
	"content/weapons/soulreaver/3/ethbk_soulreaver_3_data.tres",
	"content/weapons/soulreaver/4/ethbk_soulreaver_4_data.tres",
	"content/weapons/soulreaver/5/ethbk_soulreaver_5_data.tres",
]


# L'intro de la quête de la hache-démon (mod Interlude), avant la vague 1
const ETHIN_API_BK = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")


func _init() -> void:
	dir = ModLoaderMod.get_unpacked_dir() + MOD_ID + "/"
	# Rage : TOUTES les armes de mêlée du Berserker tournoient autour de lui
	# (la hache-démon garde son propre cyclone). En premier : la hache
	# « extends » melee_weapon.gd, l'extension doit exister avant elle.
	ModLoaderMod.install_script_extension(dir + "extensions/melee_weapon.gd")
	# Choix du perso en coop : la patate décalée à gauche de ses objets de départ
	ModLoaderMod.install_script_extension(dir + "extensions/character_panel_ui.gd")
	# Boutique (solo) : bouton « Évolution » de la hache, à côté de la hache
	ModLoaderMod.install_script_extension(dir + "extensions/shop.gd")
	# Hache maudite (stade 5) : fond doré dans les cases d'inventaire et
	# dans la fiche de l'arme
	ModLoaderMod.install_script_extension(dir + "extensions/inventory_element.gd")
	ModLoaderMod.install_script_extension(dir + "extensions/item_description.gd")
	# Classe ajoutée (Lame) : affichée aussi dans les panneaux de classes
	ModLoaderMod.install_script_extension(dir + "extensions/synergy_container.gd")
	# Hache : ni Combiner, ni Recycler, ni Mécaniser (pas de boutons)
	ModLoaderMod.install_script_extension(dir + "extensions/item_popup.gd")
	# Boutique coop : bouton Évolution dans la fiche de la hache
	ModLoaderMod.install_script_extension(dir + "extensions/coop_item_popup.gd")
	ModLoaderMod.install_script_extension(dir + "extensions/coop_shop.gd")
	# Partie avec un Berserker : matériaux et arbres rouge sang, fruits en
	# cœurs maudits (en coop : une part, selon le nombre de joueurs)
	ModLoaderMod.install_script_extension(dir + "extensions/gold.gd")
	ModLoaderMod.install_script_extension(dir + "extensions/neutral.gd")
	ModLoaderMod.install_script_extension(dir + "extensions/consumable.gd")
	# Le joueur : le vol de vie du Berserker ne soigne pas, il donne des
	# âmes à la Faucheuse d'âmes
	ModLoaderMod.install_script_extension(dir + "extensions/player.gd")
	# Scène de combat : la morsure de fin de vague de la hache-démon
	ModLoaderMod.install_script_extension(dir + "extensions/main.gd")
	# RunData : le prêt caché de la hache-démon annule exactement Légendaire
	ModLoaderMod.install_script_extension(dir + "extensions/run_data.gd")
	# Folie : toutes les signalisations au sol en rouge (arbres, tourelles…)
	ModLoaderMod.install_script_extension(dir + "extensions/entity_birth.gd")
	# Boutique : petites icônes (hache-démon / Berserker) sur les objets qui
	# donnent du Vol de vie ou des Chances de critique
	ModLoaderMod.install_script_extension(dir + "extensions/shop_item.gd")
	# Mêmes icônes sur le bouton « Prendre » des caisses et sur les choix de
	# la montée de niveau (content/ui/ethbk_icones.gd)
	ModLoaderMod.install_script_extension(dir + "extensions/upgrades_ui_player_container.gd")
	ModLoaderMod.install_script_extension(dir + "extensions/upgrade_ui.gd")
	# Inventaire de la boutique : le nom de la hache-démon au lieu de « Armes (1/6) »
	ModLoaderMod.install_script_extension(dir + "extensions/player_gear_container.gd")
	# Ramassage d'un matériau rouge sang : boules rouges au lieu de vertes
	ModLoaderMod.install_script_extension(dir + "extensions/effects_manager.gd")


func _ready() -> void:
	ModLoaderLog.info("Init", LOG_NAME)

	# Fichiers générés par Godot à partir de translations/bk.csv (au clic
	# sur « Édition » : Godot importe le CSV et crée ces deux fichiers)
	ModLoaderMod.add_translation(dir + "translations/bk.en.translation")
	ModLoaderMod.add_translation(dir + "translations/bk.fr.translation")

	# Quête de la hache-démon : l'intro avant la vague 1 (mod Interlude)
	ETHIN_API_BK.ajouter_interlude(dir + "content/intro/ethbk_intro.tres")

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

	# Armes : rangées avec celles du jeu de base (en mémoire seulement) pour
	# que le jeu les retrouve (codex, partie sauvegardée…), puis déverrouillées
	# nous-mêmes, car ProgressData a fait sa tournée des armes AVANT les mods
	# (même méthode que le Sceptre de la Magical Girl).
	var base_armes = base.weapons
	for chemin in ARMES:
		if not ResourceLoader.exists(dir + chemin):
			ModLoaderLog.warning("Arme introuvable : " + chemin, LOG_NAME)
			continue
		var arme = load(dir + chemin)
		if not base_armes.has(arme):
			base_armes.append(arme)
		arme._generate_hashes()
		if arme.unlocked_by_default and not ProgressData.weapons_unlocked.has(arme.weapon_id_hash):
			ProgressData.weapons_unlocked.push_back(arme.weapon_id_hash)
	ItemService.invalidate_weapons_cache()

	# Objets : même méthode que les armes (et que les objets de la Magical
	# Girl). Rangés avec ceux du jeu de base, ils entrent dans les listes de
	# la boutique et des caisses de toutes les patates.
	var base_objets = base.items
	for chemin in OBJETS:
		if not ResourceLoader.exists(dir + chemin):
			ModLoaderLog.warning("Objet introuvable : " + chemin, LOG_NAME)
			continue
		var objet = load(dir + chemin)
		if not base_objets.has(objet):
			base_objets.append(objet)
		objet._generate_hashes()
		if objet.unlocked_by_default and not ProgressData.items_unlocked.has(objet.my_id_hash):
			ProgressData.items_unlocked.push_back(objet.my_id_hash)
	ItemService.invalidate_items_cache()
	# La quête de la hache-démon : une ligne, grâce au mod Quests
	ETHBK_QUETES.ajouter_quete(dir + QUETE_HACHE)
	if DEBLOQUER_TOUS_LES_DANGERS:
		call_deferred("ethbk_debloquer_dangers")
	ModLoaderLog.info("Ready", LOG_NAME)


# OUTIL DE TEST (28/11) : débloque tous les niveaux de Danger, pour tous les
# persos. Le jeu le fait déjà à moitié : set_max_selectable_difficulty()
# recopie le plus haut Danger débloqué d'UN perso sur TOUS les autres. On
# met donc le Danger max sur un perso, on laisse le jeu recopier, puis on
# enregistre. Les victoires déjà gagnées (badges) ne sont pas touchées.
# Mettre à false pour arrêter (c'est déjà enregistré dans la sauvegarde).
const DEBLOQUER_TOUS_LES_DANGERS = true

func ethbk_debloquer_dangers() -> void:
	var fait = false
	# Les persos qui n'ont encore aucune fiche de Danger (souvent ceux des
	# mods) : on leur en crée une, comme le jeu (progress_data.gd)
	for perso in ItemService.characters:
		var existe = false
		for info in ProgressData.difficulties_unlocked:
			if info.character_id == perso.my_id:
				existe = true
		if not existe:
			var nouvelle = CharacterDifficultyInfo.new(perso.my_id)
			for zone in ZoneService.zones:
				if zone.unlocked_by_default:
					nouvelle.zones_difficulty_info.push_back(ZoneDifficultyInfo.new(zone.my_id))
			ProgressData.difficulties_unlocked.push_back(nouvelle)
	for info in ProgressData.difficulties_unlocked:
		for zone_info in info.zones_difficulty_info:
			if zone_info.max_selectable_difficulty < ProgressData.MAX_DIFFICULTY:
				zone_info.max_selectable_difficulty = ProgressData.MAX_DIFFICULTY
				fait = true
	if fait:
		ProgressData.set_max_selectable_difficulty()
		ProgressData.save()
		ModLoaderLog.info("Tous les niveaux de Danger sont débloqués", LOG_NAME)
