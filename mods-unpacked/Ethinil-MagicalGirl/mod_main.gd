extends Node

# Magical Girl : ajoute un personnage (la Magical Girl), son arme et ses objets.
# Mod indépendant : aucun lien avec Voyage au Centre de la Terre.

const MOD_ID = "Ethinil-MagicalGirl"
const LOG_NAME = MOD_ID

var dir := ""

# Identifiants des DLC tels que le jeu les nomme (voir ProgressData.dlc_ids)
const DLC_REQUIS = ["abyssal_terrors", "primal_dread"]

# Nos scripts d'effets personnalisés (chemins relatifs au dossier du mod)
const EFFETS = [
	"content/effects/mg_effet_transformation.gd",
	"content/effects/mg_effet_purification.gd",
	"content/effects/mg_effet_miracle.gd",
	"content/effects/mg_effet_texte.gd",
	"content/effects/mg_effet_rose_ecarlate.gd",
	"content/effects/mg_effet_montre_coeur.gd",
]

# Fiches des personnages, ajoutées à la FIN de la liste du jeu, dans cet ordre
const PERSOS = [
	"content/characters/magical_girl/magical_girl_data.tres",
	"content/characters/rose_ecarlate/rose_ecarlate_data.tres",
]

# Défis du mod (gagner avec la Magical Girl débloque la Rose Écarlate)
const DEFIS = [
	"content/challenges/chal_mg_magical_girl.tres",
	"content/challenges/chal_mg_transformations.tres",
]

# Armes du mod (une fiche par tier, comme le jeu de base)
const ARMES = [
	"content/weapons/sceptre/1/sceptre_data.tres",
	"content/weapons/sceptre/2/sceptre_2_data.tres",
	"content/weapons/sceptre/3/sceptre_3_data.tres",
	"content/weapons/sceptre/4/sceptre_4_data.tres",
	"content/weapons/rose/1/rose_data.tres",
	"content/weapons/rose/2/rose_2_data.tres",
	"content/weapons/rose/3/rose_3_data.tres",
	"content/weapons/rose/4/rose_4_data.tres",
]


# Objets du mod
const OBJETS = [
	"content/items/cristal_stellaire/cristal_stellaire_data.tres",
	"content/items/montre_coeur/montre_coeur_data.tres",
	"content/items/anul/anul_data.tres",
]

# « Comportements de joueur » : petites scènes que le jeu ajoute à la patate
# au début de chaque vague (comme l'aura de la Lanterne). Chacune décide
# elle-même si elle reste (should_add_on_spawn).
const COMPORTEMENTS = [
	"content/items/cristal_stellaire/mg_purification_behavior_data.tres",
	"content/characters/rose_ecarlate/mg_rose_ecarlate_behavior_data.tres",
	"content/items/montre_coeur/mg_montre_behavior_data.tres",
]


# _init() est appelé par ModLoader pendant le chargement des mods, AVANT qu'il
# applique les extensions de script. Les extensions doivent donc être
# déclarées ici : dans _ready() ce serait trop tard, elles seraient ignorées.
func _init() -> void:
	dir = ModLoaderMod.get_unpacked_dir() + MOD_ID + "/"

	# Transformation à mi-vague : reprend _on_HalfWaveTimer_timeout() du jeu
	ModLoaderMod.install_script_extension(dir + "extensions/main.gd")
	# Charme des ennemis : aussi actif quand on joue la Rose Écarlate
	ModLoaderMod.install_script_extension(dir + "extensions/charm_enemy_effect_behavior.gd")


func _ready() -> void:
	ModLoaderLog.info("Init", LOG_NAME)

	# Sans les deux DLC, on n'ajoute rien : le mod reste « chargé » mais vide,
	# au lieu de faire planter le jeu en cherchant des fichiers absents.
	var manquants = _dlc_manquants()
	if not manquants.empty():
		ModLoaderLog.warning("DLC manquant(s) : %s. Le mod est désactivé." % str(manquants), LOG_NAME)
		return

	# Fait connaître nos types d'effets au jeu (pour qu'il sache les recréer
	# quand il recharge une partie sauvegardée)
	for chemin in EFFETS:
		var effet = load(dir + chemin)
		if not ItemService.effects.has(effet):
			ItemService.effects.append(effet)

	# Fichiers générés par Godot à partir de translations/mg.csv
	ModLoaderMod.add_translation(dir + "translations/mg.en.translation")
	ModLoaderMod.add_translation(dir + "translations/mg.fr.translation")

	# Pas d'extension dans le menu : on range la Magical Girl directement avec
	# les patates du jeu de base (en mémoire seulement, rien n'est modifié sur
	# le disque). Tant que la fiche n'existe pas, on ne fait rien (un load()
	# sur un fichier absent ferait planter).
	# Défis : ajoutés à la liste du jeu (ChallengeService.challenges). Quand
	# on gagne une partie, le jeu complète le défi « chal_ » + nom du perso :
	# pour la Magical Girl, « chal_ethmg_magical_girl » = le nôtre.
	for chemin in DEFIS:
		var defi = load(dir + chemin)
		defi._generate_hashes()
		if not ChallengeService.challenges.has(defi):
			ChallengeService.challenges.append(defi)

	var base = ItemService.base_game_item_set
	for i in PERSOS.size():
		var chemin = PERSOS[i]
		if not ResourceLoader.exists(dir + chemin):
			ModLoaderLog.info("Fiche de personnage pas encore créée : " + chemin, LOG_NAME)
			continue
		var perso = load(dir + chemin)
		# push_back : nos persos s'ajoutent à la fin de la liste, comme ceux du jeu
		if not base.characters.has(perso):
			base.characters.push_back(perso)
		# Déverrouillage : ProgressData a fait sa tournée AVANT les mods.
		# Débloqué si « Unlocked By Default », ou si le défi qui le donne en
		# récompense est déjà réussi (sauvegarde d'une partie précédente).
		perso._generate_hashes()
		var debloque = perso.unlocked_by_default
		for chemin_defi in DEFIS:
			var defi = load(dir + chemin_defi)
			if defi.reward == perso and ChallengeService.is_challenge_completed(defi.my_id_hash):
				debloque = true
		if debloque and not ProgressData.characters_unlocked.has(perso.my_id_hash):
			ProgressData.characters_unlocked.push_back(perso.my_id_hash)

	# Armes : même principe que le perso (liste du jeu de base + déverrouillage,
	# car ProgressData a fait sa tournée des armes AVANT les mods)
	for chemin in ARMES:
		if not ResourceLoader.exists(dir + chemin):
			ModLoaderLog.warning("Arme introuvable : " + chemin, LOG_NAME)
			continue
		var arme = load(dir + chemin)
		var base_armes = ItemService.base_game_item_set.weapons
		if not base_armes.has(arme):
			base_armes.append(arme)
		arme._generate_hashes()
		if arme.unlocked_by_default and not ProgressData.weapons_unlocked.has(arme.weapon_id_hash):
			ProgressData.weapons_unlocked.push_back(arme.weapon_id_hash)

	# Objets : même principe (liste du jeu de base + déverrouillage)
	for chemin in OBJETS:
		if not ResourceLoader.exists(dir + chemin):
			ModLoaderLog.warning("Objet introuvable : " + chemin, LOG_NAME)
			continue
		var objet = load(dir + chemin)
		var base_objets = ItemService.base_game_item_set.items
		if not base_objets.has(objet):
			base_objets.append(objet)
		objet._generate_hashes()
		if objet.unlocked_by_default and not ProgressData.items_unlocked.has(objet.my_id_hash):
			ProgressData.items_unlocked.push_back(objet.my_id_hash)
		# Objet récompense d'un de nos défis pas encore réussi : on le
		# reverrouille (utile si une ancienne version du mod l'avait débloqué)
		for chemin_defi in DEFIS:
			var defi_objet = load(dir + chemin_defi)
			if defi_objet.reward == objet and not ChallengeService.is_challenge_completed(defi_objet.my_id_hash):
				ProgressData.items_unlocked.erase(objet.my_id_hash)
			# Défi DÉJÀ réussi : on s'assure que l'objet est bien débloqué.
			# (Le jeu fait cette vérification au démarrage, mais AVANT que les
			# mods ajoutent leurs objets : il ne trouve donc pas les nôtres.)
			elif defi_objet.reward == objet and not ProgressData.items_unlocked.has(objet.my_id_hash):
				ProgressData.items_unlocked.push_back(objet.my_id_hash)
				ProgressData.save()

	# Comportements : on les ajoute à la liste que player.gd parcourt au
	# début de chaque vague (EffectBehaviorService.player_effect_behaviors,
	# rempli par le jeu dans singletons/effect_behavior_service.tscn)
	for chemin in COMPORTEMENTS:
		var donnees = load(dir + chemin)
		if not EffectBehaviorService.player_effect_behaviors.has(donnees):
			EffectBehaviorService.player_effect_behaviors.append(donnees)

	# Demande au jeu de reconstruire ses listes la prochaine fois qu'on les lit
	ItemService.invalidate_items_cache()
	ItemService.invalidate_weapons_cache()
	ItemService.invalidate_characters_cache()

	# Défi « Cœur d'héroïne » : affiche la progression dans le menu des défis,
	# et le valide tout de suite si le compteur a déjà atteint l'objectif
	# (APRÈS avoir ajouté nos objets : le jeu doit trouver la Montre pour la
	# débloquer)
	load(dir + "content/challenges/mg_compteur_transformations.gd").new().verifier()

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
