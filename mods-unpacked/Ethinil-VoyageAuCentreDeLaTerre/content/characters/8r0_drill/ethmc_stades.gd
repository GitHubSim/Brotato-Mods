extends Reference

# =============================================================================
#  STADES de 8R0-DR1LL : tout ce qui dépend du % de réparation.
#
#  Le % de réparation (0 à 100) est rangé dans les EFFETS du joueur, sous la
#  clé « ethmc_reparation ». Le jeu sauvegarde tous les effets du joueur avec
#  la partie : le % est donc gardé si on quitte et qu'on reprend.
#  Le stade dont les stats sont déjà appliquées est rangé de la même façon
#  (« ethmc_stade_applique »), pour ne jamais les appliquer deux fois.
#
#  Ici il n'y a que des fonctions « static » (comme une classe utilitaire
#  statique en C#) : on les appelle avec STADES.stade(i), sans créer d'objet.
# =============================================================================

const CLE_REPARATION = "ethmc_reparation"
const CLE_STADE_APPLIQUE = "ethmc_stade_applique"

# % de réparation pour atteindre MK1, MK2, MK3, MK4
# Pièces de 10 points (avant : 8). En « anciens % » (pièces de 8) ces seuils
# valent 15 / 35 / 75 / 125 % : le MK4 demande plus que l'ancien 100 %.
const SEUILS = [12, 28, 60, 100]

# Armure par stade (pilote, MK1… MK4)
const ARMURE = [0, 10, 15, 17, 20]
# Bonus / malus TOTAUX du mecha, par stade (pilote, MK1… MK4). Un tableau
# par stat : chaque case se règle seule. (Avant : calculés « par point
# d'armure » ; au MK3-4, le mecha devient plus lourd et fragile, pour
# pousser à acheter de la défense au lieu de tout miser sur l'attaque.)
const PV_TOTAL = [0, 20, 30, 40, 50]            # PV max
const VITESSE_TOTAL = [0, -5, -15, -25, -35]    # % de Vitesse
const ESQUIVE_TOTAL = [0, -3, -6, -15, -20]     # % d'Esquive

# Dessins des stades (déjà à la taille du jeu). Chaque MK = un CORPS sans
# canon + un CANON à part qui tourne vers la cible. Réglages calculés à partir
# des images d'Ethinil :
#   offset      = coin haut-gauche du corps (les pieds tombent au sol, y = 33)
#   hauteur     = hauteur visible du corps (pour la hitbox et l'ombre)
#   attache     = point du corps où le canon est fixé (le bout du support)
#   pivot       = décalage de l'image du canon pour que son pied soit sur
#                 son point de rotation
#   bouche      = bout du canon, mesuré depuis le pied (là où part le rayon)
#   angle_canon = inclinaison du tube dans l'image (degrés, 0 = horizontal)
#   rivet       = (facultatif) taille du rivet posé sur le pied du canon
#                 (1 = 64 px ; absent = pas de rivet)
const DOSSIER = "res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/stades/"
const DONNEES = {
	1: {"corps": "ethmc_mk1_corps.png", "canon": "ethmc_mk1_canon.png", "offset": Vector2(-40.4, -67.0), "hauteur": 100.0,
		"attache": Vector2(30.4, -53.6), "pivot": Vector2(-11.2, -32.4), "bouche": Vector2(29.6, -20.4), "angle_canon": 1.3},
	2: {"corps": "ethmc_mk2_corps.png", "canon": "ethmc_mk2_canon.png", "offset": Vector2(-48.5, -97.0), "hauteur": 130.0,
		"attache": Vector2(33.9, -91.9), "pivot": Vector2(-13.7, -39.6), "bouche": Vector2(36.2, -24.9), "angle_canon": 1.3},
	3: {"corps": "ethmc_mk3_corps.png", "canon": "ethmc_mk3_canon.png", "offset": Vector2(-67.8, -117.0), "hauteur": 150.0,
		"attache": Vector2(36.7, -92.2), "pivot": Vector2(-14.4, -43.1), "bouche": Vector2(53.5, -29.7), "angle_canon": -8.1},
	4: {"corps": "ethmc_mk4_corps.png", "canon": "ethmc_mk4_canon.png", "offset": Vector2(-83.8, -142.0), "hauteur": 175.0,
		"attache": Vector2(42.3, -116.0), "pivot": Vector2(-12.8, -55.9), "bouche": Vector2(73.2, -34.4), "angle_canon": 3.2, "rivet": 0.22},
}
# Rotation du canon : vitesse (plus grand = plus vif) et limites (degrés ;
# 0 = vers l'avant, négatif = vers le haut)
const VITESSE_CANON = 10.0
const CANON_MIN = -100.0   # (plus utilisé : le canon tourne à 360°)
const CANON_MAX = 70.0
# Angle du canon au repos (pas de cible)
const CANON_REPOS = -15.0

# L'ARME du mecha change avec le stade : Sparky, le petit flingue laser (à
# pied), puis Ember, Blaze, Scorch, Inferno (MK1 à MK4), échangées
# automatiquement à chaque changement de stade. Sparky n'existe que dans la
# quête 8R0-DR1LL (le Pilote, lui, a le Contrôleur de drone).
const ARMES_PAR_STADE = [
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/weapons/flingue_laser/1/ethmc_flingue_laser_data.tres",
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/weapons/laser_mecha/ethmc_laser_1_data.tres",
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/weapons/laser_mecha/ethmc_laser_2_data.tres",
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/weapons/laser_mecha/ethmc_laser_3_data.tres",
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/weapons/laser_mecha/ethmc_laser_4_data.tres",
]
# Les armes PROPRES au mecha (Sparky et la MK-Gun) : ni recyclables, ni
# combinables, ni mécanisables avant le MK4
const IDS_ARMES_MECHA = ["weapon_ethmc_sparky", "weapon_ethmc_laser"]
# Les armes que le mecha REMPLACE quand il change de stade (les mêmes)
const IDS_ARMES_REMPLACEES = IDS_ARMES_MECHA

# Taille du rayon de Sparky par stade (pilote, MK1… MK4)
const ECHELLE_RAYON = [1.0, 1.5, 2.0, 2.6, 3.3]

# Part du rebond de la patate (marche, respiration) recopiée sur le mecha :
# 0 = rien, 1 = rebondit autant que la patate. Le rebond de la patate est
# trop « léger » pour un mecha : on le coupe (0) et on fait nos PROPRES pas
# lourds juste en dessous.
const AMORTI = 0.0

# PAS LOURDS du mecha quand il marche (ethmc_mecha_noeud.gd) : à chaque pas
# le corps se soulève un peu (en pixels) et penche d'un côté puis de
# l'autre (en degrés). Un mecha plus gros fait des pas plus lents.
const PAS_HAUTEUR = [0.0, 4.0, 5.0, 6.0, 7.0]          # par stade
const PAS_PAR_SECONDE = [0.0, 3.2, 2.9, 2.6, 2.3]      # par stade
const PAS_INCLINAISON = 2.5                            # degrés
const PAS_DEMARRAGE = 6.0   # vitesse à laquelle les pas s'installent / s'arrêtent
# Hauteur visible de la patate du jeu (pour comparer)
const HAUTEUR_PATATE = 70.0


static func _effets(player_index: int) -> Dictionary:
	return RunData.get_player_effects(player_index)


static func reparation(player_index: int) -> int:
	return int(_effets(player_index).get(Keys.generate_hash(CLE_REPARATION), 0))


# 0 = pilote à pied, 1 à 4 = MK1 à MK4
static func stade_pour(pourcentage: int) -> int:
	var s = 0
	for i in SEUILS.size():
		if pourcentage >= SEUILS[i]:
			s = i + 1
	return s


# STADE ACTIF = le MK que le joueur a vraiment (dessin, arme, stats).
# Atteindre un seuil ne suffit plus : le nouveau MK est « prêt », et le
# joueur doit l'ASSEMBLER dans la fenêtre du mecha (avec la cinématique).
# Vieilles parties (avant ce changement) : on reprend le stade déjà appliqué.
const CLE_STADE_ACTIF = "ethmc_stade_actif"


static func stade(player_index: int) -> int:
	var effets = _effets(player_index)
	var defaut = int(effets.get(Keys.generate_hash(CLE_STADE_APPLIQUE), 0))
	return int(effets.get(Keys.generate_hash(CLE_STADE_ACTIF), defaut))


# Le MK que permet le % de réparation (peut être plus haut que le stade actif)
static func stade_disponible(player_index: int) -> int:
	return stade_pour(reparation(player_index))


# 2e condition pour assembler un MK : assez d'INGÉNIERIE (index = MK visé)
const INGENIERIE_REQUISE = [0, 5, 10, 15, 20]


static func ingenierie(player_index: int) -> int:
	return int(Utils.get_stat(Keys.generate_hash("stat_engineering"), player_index))


# Le % permet un nouveau MK (même s'il manque de l'Ingénierie)
static func stade_suivant_atteint(player_index: int) -> bool:
	return stade_disponible(player_index) > stade(player_index)


# Ingénierie suffisante pour le MK suivant ?
static func ingenierie_ok(player_index: int) -> bool:
	var suivant = stade(player_index) + 1
	if suivant >= INGENIERIE_REQUISE.size():
		return false
	return ingenierie(player_index) >= INGENIERIE_REQUISE[suivant]


# 3e condition : des PIÈCES MÉCAS, DÉPENSÉES à l'assemblage (index = MK visé)
const PIECES_MECAS_REQUISES = [0, 1, 2, 3, 4]


static func pieces_mecas_requises(player_index: int) -> int:
	var suivant = stade(player_index) + 1
	if suivant >= PIECES_MECAS_REQUISES.size():
		return 0
	return PIECES_MECAS_REQUISES[suivant]


static func pieces_mecas_ok(player_index: int) -> bool:
	return RunData.get_player_meca_parts(player_index) >= pieces_mecas_requises(player_index)


# Un nouveau MK peut être assemblé (% atteint, assez d'Ingénierie ET de
# pièces mécas) ?
static func assemblage_pret(player_index: int) -> bool:
	return (stade_suivant_atteint(player_index) and ingenierie_ok(player_index)
		and pieces_mecas_ok(player_index))


# Assemble le MK suivant (un seul cran à la fois : la cinématique montre
# chaque MK). Puis met les stats, l'arme… à jour.
static func assembler(player_index: int, joueur = null) -> void:
	if not assemblage_pret(player_index):
		return
	# On paie les pièces mécas AVANT de changer de stade (le coût dépend
	# du stade visé)
	RunData.remove_meca_parts(pieces_mecas_requises(player_index), player_index)
	_effets(player_index)[Keys.generate_hash(CLE_STADE_ACTIF)] = stade(player_index) + 1
	appliquer_stats(player_index, joueur)


# Applique la DIFFÉRENCE de stats entre le stade déjà appliqué et le stade
# actuel. Appelée à chaque changement, et sans risque si rien n'a changé.
static func appliquer_stats(player_index: int, joueur = null) -> void:
	var effets = _effets(player_index)
	var cle_stade = Keys.generate_hash(CLE_STADE_APPLIQUE)
	var ancien = int(effets.get(cle_stade, 0))
	var nouveau = stade(player_index)
	if ancien == nouveau:
		return
	# On ajoute la DIFFÉRENCE entre les deux stades (marche aussi en reculant)
	_ajouter_stat(effets, "stat_armor", ARMURE[nouveau] - ARMURE[ancien])
	_ajouter_stat(effets, "stat_max_hp", PV_TOTAL[nouveau] - PV_TOTAL[ancien])
	_ajouter_stat(effets, "stat_speed", VITESSE_TOTAL[nouveau] - VITESSE_TOTAL[ancien])
	_ajouter_stat(effets, "stat_dodge", ESQUIVE_TOTAL[nouveau] - ESQUIVE_TOTAL[ancien])
	effets[cle_stade] = nouveau
	changer_arme(player_index, joueur)
	# Prévient le jeu que les stats ont changé
	Utils.reset_stat_cache(player_index)
	RunData._are_player_stats_dirty[player_index] = true
	if joueur != null and is_instance_valid(joueur):
		_recalculer_pv(joueur)


static func _ajouter_stat(effets: Dictionary, nom: String, valeur: int) -> void:
	if valeur == 0:
		return
	var h = Keys.generate_hash(nom)
	effets[h] = effets.get(h, 0) + valeur


# Même méthode que Transformations : recalcule tout de suite, et empêche les
# PV actuels de dépasser les PV max (le jeu ne le fait pas quand ils baissent)
static func _recalculer_pv(joueur) -> void:
	joueur.update_player_stats()
	if joueur.current_stats.health > joueur.max_stats.health:
		joueur.current_stats.health = joueur.max_stats.health
	joueur.emit_signal("health_updated", joueur, joueur.current_stats.health, joueur.max_stats.health)


# Remplace l'arme du mecha (Sparky, Ember…) par celle du stade actuel, dans
# les données de la partie (RunData) et, en combat, sur le joueur.
static func changer_arme(player_index: int, joueur = null) -> void:
	var voulue = load(ARMES_PAR_STADE[stade(player_index)])
	var armes: Array = RunData.get_player_weapons_ref(player_index)
	for i in armes.size():
		var arme = armes[i]
		if not IDS_ARMES_REMPLACEES.has(arme.weapon_id) or arme.my_id == voulue.my_id:
			continue
		RunData.remove_weapon_by_index(i, player_index)
		var nouvelle = RunData.add_weapon(voulue, player_index)
		# En combat : on remplace aussi le nœud de l'arme sur le joueur
		if joueur != null and is_instance_valid(joueur):
			for noeud in joueur.current_weapons.duplicate():
				if is_instance_valid(noeud) and IDS_ARMES_REMPLACEES.has(noeud.weapon_id):
					joueur.current_weapons.erase(noeud)
					noeud.queue_free()
			joueur.add_weapon(nouvelle, RunData.get_player_weapons_ref(player_index).size() - 1)
		return
