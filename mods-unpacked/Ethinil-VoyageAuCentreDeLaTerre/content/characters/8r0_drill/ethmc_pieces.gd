extends Reference

# =============================================================================
#  PIÈCES de 8R0-DR1LL : quel objet répare quelle pièce, et l'installation.
#
#  6 pièces, POINTS_PAR_PIECE points de réparation chacune (10 → 60 au total).
#  Un objet installé donne des points selon son RANG : I (blanc) = 1,
#  II (bleu) = 2, III (violet) = 3, IV (rouge) = 4. On ne peut donc pas
#  réparer tout le mecha avec des objets blancs à bas prix.
#  % de réparation global = points / total (il décide du stade MK, voir
#  ethmc_stades.gd). Une pièce pleine ne prend plus d'objets (les points en
#  trop d'un dernier objet sont perdus).
#
#  « Installer » un objet (bouton de la boutique, extensions/shop_item.gd) :
#  il coûte un peu PLUS cher que l'achat normal (SURCOUTS), mais l'objet va
#  dans l'inventaire avec son effet TOUT DE SUITE, ET il répare sa pièce
#  d'un cran. Acheter normalement ne répare rien.
#
#  Rangement : dans les EFFETS du joueur (sauvegardés avec la partie), clé
#  « ethmc_installes » = 6 listes d'identifiants (une par pièce) et clé
#  « ethmc_points » = 6 nombres de points.
# =============================================================================

const STADES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")

const CLE_INSTALLES = "ethmc_installes"
const CLE_POINTS = "ethmc_points"
const POINTS_PAR_PIECE = 10
# Surcoût du bouton « Installer » par rapport au prix d'achat (en %),
# PROGRESSIF selon le stade ACTUEL du mecha (index = stade, voir
# ethmc_stades.gd) : vers le MK1 +10 %, vers le MK2 +20 %, vers le MK3
# +30 %, vers le MK4 +40 %. Au début on est pauvre : réparer coûte peu.
const SURCOUTS = [10, 20, 30, 40]

# JOKERS (« Rafistoler » à l'écran, dans la fenêtre du mecha) : +1 point à
# une pièce au choix, payé en pièces mécas. Le prix dépend du stade ACTUEL
# (index = stade) : 1 en pilote, 2 en MK1, 3 en MK2, 4 en MK3. Au MK4 le
# mecha est fini : les pièces mécas servent alors à « Améliorer méca »
# l'arme, comme pour les autres persos (extensions/item_service.gd).
const COUTS_JOKER = [1, 2, 3, 4]
# Nombre de jokers déjà utilisés (effets du joueur, sauvegardé)
const CLE_JOKERS = "ethmc_jokers"
# Un joker est noté dans la liste de sa pièce avec cet identifiant (ce
# n'est pas un objet du jeu : la fiche l'affiche à part)
const ID_JOKER = "ethmc_joker"
const ICONE_JOKER = "res://items/materials/meca_part_ui.png"

# BONUS PROGRESSIF DES PIÈCES (12/12) : chaque point de réparation d'une
# pièce donne TOUT DE SUITE la valeur ci-dessous dans sa stat. Une pièce
# finie (10 points) donne donc 10 × la valeur. Avant : un bonus fixe donné
# seulement à la fin, ce qui rendait la progression « en marches ».
# [nom de la stat, valeur PAR POINT] (index = pièce)
const BONUS_PIECE = [
	["stat_armor", 1],              # Blindage : +1 Armure par point (+10)
	["stat_crit_chance", 1],        # Cockpit : +1 % Chance Critique (+10 %)
	["stat_percent_damage", 1],     # Canon : +1 % Dégâts (+10 %)
	["stat_speed", 1],              # Jambes : +1 % Vitesse (+10 %)
	["stat_attack_speed", 1],       # Bras : +1 % Vitesse d'Attaque (+10 %)
	["stat_hp_regeneration", 1],    # Réacteur : +1 Régénération de PV (+10)
]
# Points déjà comptés dans le bonus, par pièce (6 nombres, sauvegardés avec
# la partie). Nouvelle clé : l'ancienne (« ethmc_bonus_pieces ») gardait
# 6 vrai/faux, on ne la relit pas.
const CLE_BONUS = "ethmc_bonus_points"

# Ordre des pièces (index 0 à 5) et clé de traduction de leur nom
const PIECES = ["blindage", "cockpit", "canon", "jambes", "bras", "reacteur"]
const NOMS = ["ETHMC_PIECE_BLINDAGE", "ETHMC_PIECE_COCKPIT", "ETHMC_PIECE_CANON",
	"ETHMC_PIECE_JAMBES", "ETHMC_PIECE_BRAS", "ETHMC_PIECE_REACTEUR"]

# Objet du jeu -> pièce qu'il répare (table du doc « objets candidats »,
# à vérifier par Ethinil)
# Liste ÉQUILIBRÉE : chaque pièce a le MÊME nombre d'objets de chaque
# rareté (3 blancs, 5 bleus, 4 violets, 3 rouges ; les Jambes n'ont que 2
# rouges, mais l'Exosquelette, universel, compense). Sinon certaines
# pièces se remplissent toutes seules et les dernières traînent.
const OBJETS = {
	# 0 : Blindage / châssis
	"item_helmet": 0, "item_vacdlt_casque_mineur": 0, "item_duct_tape": 0,
	"item_metal_plate": 0, "item_padding": 0, "item_reinforced_steel": 0, "item_titanium_excess": 0, "item_leather_vest": 0,
	"item_alloy": 0, "item_barricade": 0, "item_warrior_helmet": 0, "item_nail": 0,
	"item_anvil": 0, "item_seashell": 0, "item_giant_belt": 0,
	# 1 : Cockpit / électronique
	"item_pencil": 1, "item_rusty_antenna": 1, "item_book": 1,
	"item_jamming_backpack": 1, "item_vacdlt_lampe_frontale": 1, "item_gambling_token": 1, "item_pile_of_books": 1, "item_cyberball": 1,
	"item_strange_book": 1, "item_wandering_bot": 1, "item_lifeform_scanner": 1, "item_pocket_watch": 1,
	"item_night_goggles": 1, "item_raptor_eye": 1, "item_diploma": 1,
	# 2 : Canon laser / armement
	"item_lens": 2, "item_sharp_bullet": 2, "item_glasses": 2,
	"item_energy_bracelet": 2, "item_missile": 2, "item_scope": 2, "item_small_magazine": 2, "item_spyglass": 2,
	"item_coil": 2, "item_silver_bullet": 2, "item_turret_laser": 2, "item_glass_cannon": 2,
	"item_heavy_bullets": 2, "item_explosive_shells": 2, "item_ricochet": 2,
	# 3 : Jambes / mobilité
	"item_landmines": 3, "item_propeller_hat": 3, "item_ethmc_piston": 3,
	"item_bot_o_mine": 3, "item_wheelbarrow": 3, "item_black_belt": 3, "item_clockwork_wasp": 3, "item_compass": 3,
	"item_tractor": 3, "item_plastic_boots": 3, "item_ball_and_chain": 3, "item_shackles": 3,
	"item_jetpack": 3, "item_magma_boots": 3,
	# 4 : Bras / outils
	"item_turret": 4, "item_dynamite": 4, "item_boxing_glove": 4,
	"item_cog": 4, "item_metal_detector": 4, "item_turret_flame": 4, "item_whetstone": 4, "item_catling_gun": 4,
	"item_toolbox": 4, "item_improved_tools": 4, "item_handcuffs": 4, "item_plastic_explosive": 4,
	"item_robot_arm": 4, "item_cybernetic_arm": 4, "item_big_arms": 4,
	# 5 : Réacteur / énergie
	"item_charcoal": 5, "item_boiling_water": 5, "item_toxic_sludge": 5,
	"item_campfire": 5, "item_fuel_tank": 5, "item_pocket_factory": 5, "item_recycling_machine": 5, "item_acid": 5,
	"item_power_generator": 5, "item_exothermic_reaction": 5, "item_flare": 5, "item_lighthouse": 5,
	"item_failsafe_core": 5, "item_sifds_relic": 5, "item_lantern": 5,
}

# PIÈCE UNIVERSELLE : l'Exosquelette (rouge, pas unique) va dans la pièce
# LA MOINS AVANCÉE au moment où on l'installe. Ce n'est jamais mémorisé
# à l'avance : si une pièce avance entre-temps (rafistolage, autre objet),
# la « moins avancée » est simplement recalculée à chaque fois.
const OBJETS_UNIVERSELS = ["item_exoskeleton"]


const ID_PERSO = "character_ethmc_8r0_drill"

# Icônes des pièces (affichées sur les cartes de la boutique et des caisses)
const ICONES = "res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/icones/ethmc_piece_%s.png"


# load() renvoie une « Resource » générique : on précise « as Texture »,
# sinon Godot refuse (la fonction promet de renvoyer une Texture)
static func icone(piece: int) -> Texture:
	return load(ICONES % PIECES[piece]) as Texture


# Ce joueur a-t-il le MECHA 8R0-DR1LL ? C'est LA question que se posent
# toutes les mécaniques du mecha (bouton en boutique, Installer, tas de
# ferraille, fenêtre, cinématique, mecha en combat).
# Depuis le 17/12, le Pilote est un perso CLASSIQUE (6 emplacements
# d'armes, Sparky) et le mecha est une QUÊTE (content/quete_mecha/), que
# tout le monde peut prendre (c'est la quête prévue pour le Pilote).
# On regarde si la quête est dans les OBJETS du joueur, plutôt que de
# demander au mod Quests (ETHQ.a_la_quete) : le suivi du mod Quests n'est
# pas sauvegardé (une partie reprise l'oublierait), les objets si.
const ID_QUETE = "item_ethmc_quete_mecha"


static func a_le_mecha(player_index: int) -> bool:
	if player_index < 0 or player_index >= RunData.players_data.size():
		return false
	for objet in RunData.players_data[player_index].items:
		if objet != null and objet.my_id == ID_QUETE:
			return true
	return false


# Ce joueur joue-t-il le Pilote (le personnage) ?
static func est_le_pilote(player_index: int) -> bool:
	if player_index < 0 or player_index >= RunData.players_data.size():
		return false
	var perso = RunData.get_player_character(player_index)
	return perso != null and perso.my_id == ID_PERSO


# Pièce réparée par cet objet (-1 = aucune). Pour un objet universel, il
# faut le joueur (sa pièce la moins avancée) ; sans joueur : -1.
static func piece_de(item, player_index: int = -1) -> int:
	if item == null or not (item is ItemData):
		return -1
	if est_universel(item):
		return piece_la_moins_avancee(player_index) if player_index >= 0 else -1
	return int(OBJETS.get(item.my_id, -1))


static func est_universel(item) -> bool:
	return item != null and OBJETS_UNIVERSELS.has(item.my_id)


# Dans la liste (pièce fixe ou universel) ?
static func dans_la_liste(item) -> bool:
	return item != null and (OBJETS.has(item.my_id) or est_universel(item))


# La pièce pas encore réparée qui a le moins de points (à égalité : la
# première dans l'ordre des pièces). -1 si tout est réparé.
static func piece_la_moins_avancee(player_index: int) -> int:
	var meilleure = -1
	for piece in PIECES.size():
		if est_reparee(player_index, piece):
			continue
		if meilleure < 0 or nombre(player_index, piece) < nombre(player_index, meilleure):
			meilleure = piece
	return meilleure


# Plus besoin de cet objet pour le mecha ? (pour « Démonter ») : sa pièce
# est réparée ; pour un universel, tout le mecha l'est.
static func plus_utile(item, player_index: int) -> bool:
	if est_universel(item):
		return piece_la_moins_avancee(player_index) < 0
	var piece = piece_de(item)
	return piece >= 0 and est_reparee(player_index, piece)



# Les 6 listes d'objets installés (créées au premier appel)
static func installes(player_index: int) -> Array:
	var effets = RunData.get_player_effects(player_index)
	var cle = Keys.generate_hash(CLE_INSTALLES)
	var listes = effets.get(cle, null)
	if not (listes is Array) or listes.size() != PIECES.size():
		listes = []
		for _i in PIECES.size():
			listes.append([])
		effets[cle] = listes
	return listes


# Les 6 compteurs de points (créés au premier appel)
static func points_pieces(player_index: int) -> Array:
	var effets = RunData.get_player_effects(player_index)
	var cle = Keys.generate_hash(CLE_POINTS)
	var points = effets.get(cle, null)
	if not (points is Array) or points.size() != PIECES.size():
		points = []
		for _i in PIECES.size():
			points.append(0)
		effets[cle] = points
	return points


# Points de réparation d'une pièce (au plus POINTS_PAR_PIECE)
static func nombre(player_index: int, piece: int) -> int:
	return int(min(points_pieces(player_index)[piece], POINTS_PAR_PIECE))


static func est_reparee(player_index: int, piece: int) -> bool:
	return nombre(player_index, piece) >= POINTS_PAR_PIECE


# Points qu'apporte un objet : son rang + 1 (tier 0 = rang I = 1 point)
static func points_objet(item) -> int:
	return int(item.tier) + 1


# Le bouton « Installer » doit-il apparaître pour cet objet ?
static func peut_installer(item, player_index: int) -> bool:
	if not a_le_mecha(player_index):
		return false
	var piece = piece_de(item, player_index)
	return (piece >= 0 and not est_reparee(player_index, piece)
		and int(item.tier) >= tier_minimum(player_index))


# Rareté minimale pour installer, d'après le MK actuel (on vise le suivant) :
#   vers MK1 : tout (blanc compris) ; vers MK2 : bleu et plus ;
#   vers MK3 : violet et plus ; vers MK4 : rouge seulement.
# (0 = blanc, 1 = bleu, 2 = violet, 3 = rouge, comme item.tier dans le jeu)
# DÉSACTIVÉ pour l'instant (tout à 0 = toutes les raretés acceptées).
# Pour l'essayer : [0, 1, 2, 3]
const TIER_MINIMUM = [0, 0, 0, 0]

static func tier_minimum(player_index: int) -> int:
	var s = STADES.stade(player_index)
	return TIER_MINIMUM[int(min(s, TIER_MINIMUM.size() - 1))]


# Surcoût (en %) pour ce joueur, d'après son stade actuel
static func surcout(player_index: int) -> int:
	var stade = STADES.stade(player_index)
	return SURCOUTS[int(min(stade, SURCOUTS.size() - 1))]


static func prix_installation(prix_achat: int, player_index: int) -> int:
	# Excès de titane (Primal Dread) : « -25 % prix de démontage ». Il réduit
	# AUSSI le surcoût d'installation (pas le prix de l'objet lui-même :
	# installer ne coûte jamais moins cher qu'acheter). 4 excès = surcoût nul.
	var reduction = RunData.get_player_effect(Keys.dismantle_price_hash, player_index)
	var surcout_reel = surcout(player_index) * max(0.0, 1.0 + reduction / 100.0)
	return int(max(1, round(prix_achat * (100 + surcout_reel) / 100.0)))


# Caisse : l'objet est gratuit, on ne paie que le SURCOÛT qu'on aurait payé
# en plus du prix d'achat pour l'installer en boutique
static func surcout_caisse(item, player_index: int) -> int:
	var prix_achat = ItemService.get_value(RunData.current_wave, item.value, player_index, true, item is WeaponData, item.my_id_hash)
	return int(max(1, prix_installation(prix_achat, player_index) - prix_achat))


# Installe l'objet : il est donné au joueur tout de suite (comme un achat :
# inventaire + effets), et noté dans sa pièce. Puis le % de réparation (et
# le stade) est recalculé.
static func installer(item, player_index: int) -> void:
	if piece_de(item, player_index) < 0:
		return
	RunData.add_item_triggering_stat_gain_effects(item, player_index)
	noter(item, player_index)


# Compte l'objet pour sa pièce SANS le donner (il est donné par ailleurs :
# par exemple « Prendre » d'une caisse). Puis recalcule le % et le stade.
static func noter(item, player_index: int) -> void:
	# (universel : la pièce est choisie ICI, au moment même de l'installation)
	var piece = piece_de(item, player_index)
	if piece < 0:
		return
	installes(player_index)[piece].append(item.my_id)
	var points = points_pieces(player_index)
	points[piece] = int(min(int(points[piece]) + points_objet(item), POINTS_PAR_PIECE))
	_maj_pourcentage(player_index)


# ---------------------------------------------------------------------------
#  JOKERS : +1 point à une pièce au choix, payé en pièces mécas
# ---------------------------------------------------------------------------
static func jokers_utilises(player_index: int) -> int:
	return int(RunData.get_player_effects(player_index).get(Keys.generate_hash(CLE_JOKERS), 0))


# Prix d'un joker selon le stade actuel (1, 2, 3, 4)
static func cout_joker(player_index: int) -> int:
	var s = STADES.stade(player_index)
	return COUTS_JOKER[int(min(s, COUTS_JOKER.size() - 1))]


static func peut_joker(player_index: int, piece: int) -> bool:
	return (piece >= 0 and not est_reparee(player_index, piece)
		and RunData.get_player_meca_parts(player_index) >= cout_joker(player_index))


static func utiliser_joker(player_index: int, piece: int) -> void:
	if not peut_joker(player_index, piece):
		return
	var cout = cout_joker(player_index)
	RunData.remove_meca_parts(cout, player_index)
	var effets = RunData.get_player_effects(player_index)
	effets[Keys.generate_hash(CLE_JOKERS)] = jokers_utilises(player_index) + 1
	installes(player_index)[piece].append(ID_JOKER)
	var points = points_pieces(player_index)
	points[piece] = int(min(int(points[piece]) + 1, POINTS_PAR_PIECE))
	_maj_pourcentage(player_index)


# KIT DE DÉPART : le pilote commence avec quelques pièces mécas (de quoi
# faire 3 rafistolages à 1 pièce dès la 1re boutique). Donné une seule fois
# par partie (clé CLE_KIT, sauvegardée).
const KIT_PIECES_MECAS = 3
const CLE_KIT = "ethmc_kit_donne"


static func donner_kit(player_index: int) -> void:
	var effets = RunData.get_player_effects(player_index)
	var cle = Keys.generate_hash(CLE_KIT)
	if effets.get(cle, false):
		return
	effets[cle] = true
	RunData.add_meca_parts(KIT_PIECES_MECAS, player_index)


# L'objet du jeu à partir de son identifiant texte (« item_pencil »), ou
# null. Le jeu compare des « hash » (un nombre calculé depuis le texte).
# On ne passe pas par ItemService.get_item_from_id : il s'arrête net
# (assert) si l'objet n'existe pas.
static func objet_par_id(id: String):
	var cle = Keys.generate_hash(id)
	for objet in ItemService.get_items():
		if objet.my_id_hash == cle:
			return objet
	return null


static func total(player_index: int) -> int:
	var n = 0
	for p in PIECES.size():
		n += nombre(player_index, p)
	return n


# Texte du bonus d'une pièce pour un nombre de points : « +4 % Vitesse »
# (nom de la stat traduit par le jeu : « STAT_SPEED » = « % Vitesse »).
# Sans nombre de points : le bonus d'une pièce finie.
static func texte_bonus(piece: int, nb_points: int = POINTS_PAR_PIECE) -> String:
	var bonus = BONUS_PIECE[piece]
	return "+%d %s" % [bonus[1] * nb_points, TranslationServer.translate(bonus[0].to_upper())]


# Donne le bonus des points gagnés depuis la dernière fois : on note dans
# CLE_BONUS combien de points de chaque pièce sont déjà comptés, et on
# n'ajoute que la différence (jamais deux fois le même point).
static func _donner_bonus(player_index: int) -> void:
	var effets = RunData.get_player_effects(player_index)
	var cle = Keys.generate_hash(CLE_BONUS)
	var comptes = effets.get(cle, null)
	if not (comptes is Array) or comptes.size() != PIECES.size():
		comptes = []
		for _i in PIECES.size():
			comptes.append(0)
		effets[cle] = comptes
	var change = false
	for piece in PIECES.size():
		var nouveaux = nombre(player_index, piece) - int(comptes[piece])
		if nouveaux <= 0:
			continue
		comptes[piece] = int(comptes[piece]) + nouveaux
		var h = Keys.generate_hash(BONUS_PIECE[piece][0])
		effets[h] = effets.get(h, 0) + BONUS_PIECE[piece][1] * nouveaux
		change = true
	if change:
		# Prévient le jeu que les stats ont changé
		Utils.reset_stat_cache(player_index)
		RunData._are_player_stats_dirty[player_index] = true


static func _maj_pourcentage(player_index: int) -> void:
	_donner_bonus(player_index)
	var pourcentage = int(floor(100.0 * total(player_index) / (POINTS_PAR_PIECE * PIECES.size())))
	var effets = RunData.get_player_effects(player_index)
	effets[Keys.generate_hash(STADES.CLE_REPARATION)] = pourcentage
	STADES.appliquer_stats(player_index, null)


# -----------------------------------------------------------------------------
#  DÉMONTER (boutique) : comme les armes mécanisées du jeu, seuls CERTAINS
#  objets portent une pièce méca. Le tirage est fait UNE fois, quand
#  l'objet apparaît en boutique (extensions/item_service.gd) : l'objet tiré
#  est une copie marquée « ethmc_demontable ». Il reste démontable s'il
#  est verrouillé et revient la vague suivante.
# -----------------------------------------------------------------------------
const CHANCE_DEMONTABLE = 0.2
const META_DEMONTABLE = "ethmc_demontable"


static func marquer_demontable(item, player_index: int):
	if not (item is ItemData) or item is WeaponData:
		return item
	if not a_le_mecha(player_index) or not dans_la_liste(item):
		return item
	if randf() >= CHANCE_DEMONTABLE:
		return item
	var copie = item.duplicate()
	copie.set_meta(META_DEMONTABLE, true)
	return copie


static func est_demontable(item) -> bool:
	return item != null and item.has_meta(META_DEMONTABLE)
