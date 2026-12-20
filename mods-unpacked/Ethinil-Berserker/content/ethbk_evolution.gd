extends Reference

# =============================================================================
#  Évolution de la Faucheuse d'âmes : la logique, pour UN joueur donné.
#  Utilisée par la boutique solo (extensions/shop.gd, bouton à côté de la
#  hache) ET par la boutique coop (extensions/coop_shop.gd, bouton dans la
#  fiche de la hache). Fonctions « static » : on les appelle sur le script
#  chargé, ETHBK_EVOLUTION.evoluer(self, player_index).
#
#  Deux conditions pour évoluer : assez d'âmes (SEUILS_AMES) et payer le prix
#  en PV max, comptant (PRIX_PV_MAX) : une évolution qui ferait tomber les
#  PV max à 0 est refusée.
#  VERSION DE TEST : tant que TEST_SANS_AMES est vrai, les âmes ne sont pas
#  exigées (elles sont comptées et affichées, mais pas obligatoires).
# =============================================================================

const ID_HACHE = "weapon_ethbk_soulreaver"
const ETHBK_QUETES = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")
const DOSSIER = "res://mods-unpacked/Ethinil-Berserker/"
# Une fiche par stade, dans l'ordre (stade 1 = indice 0)
const STADES = [
	"content/weapons/soulreaver/1/ethbk_soulreaver_1_data.tres",
	"content/weapons/soulreaver/2/ethbk_soulreaver_2_data.tres",
	"content/weapons/soulreaver/3/ethbk_soulreaver_3_data.tres",
	"content/weapons/soulreaver/4/ethbk_soulreaver_4_data.tres",
	"content/weapons/soulreaver/5/ethbk_soulreaver_5_data.tres",
]

# Âmes à absorber pour passer au stade suivant (indice = stade actuel - 1),
# en TOTAL depuis le début de la partie.
# Calcul (26/11) : chaque stade demande moitié plus d'âmes NOUVELLES que le
# précédent (facteur r = 1,5) : 50, puis 75, 113, 169 -> totaux 50 / 125 /
# 238 / 406, arrondis à la dizaine (nombres ronds, choix d'Ethinil).
# Visée : stades 2, 3, 4, 5 vers les vagues 6, 10, 14, 18 (mesuré : 8 âmes
# fin vague 3, 29 fin vague 5, avec 10 % de vol de vie).
const SEUILS_AMES = [66, 166, 1066, 2066]   # 19/12 soir : 66 / 166 / 1066 / 2066 (avant 66 / 166 / 666 / 1666 : T5 dès la vague 17). 28/11 : 40 / 140 / 270 / 460
# VERSION DE TEST : tant que c'est vrai, l'évolution est possible même sans
# assez d'âmes (le bouton affiche « 12 / 50 » mais reste utilisable), pour
# tester les stades. Mettre à false pour exiger les âmes.
const TEST_SANS_AMES = false
# Prix de l'évolution en PV max, payé comptant (indice = stade actuel - 1).
# VALEURS DE TEST, à équilibrer.
const PRIX_PV_MAX = [26, 36, 56, 66]   # 19/12 : 26 / 36 / 56 / 66 (avant 20 / 30 / 40 / 50)

# MALÉDICTION (27/11) : la hache-démon est une VRAIE arme maudite du DLC
# du stade 1 au stade 4, et elle est APAISÉE au stade 5 (plus maudite :
# malédiction levée, plus de morsure, vol de vie normal).
#  - Stade 1 : maudite par le jeu lui-même, dès le départ (effet de départ
#    « cursed_starting_weapon » du perso, comme les persos du DLC) : puissance
#    fixe de 40 %.
#  - Stades 2 à 4 : maudite à l'évolution par la même fonction du DLC
#    (curse_item de dlcs/dlc_1/dlc_1_data.gd), réglages normaux du jeu :
#    40 % ± 30 % au hasard, +2 % par vague jouée. TOUT est renforcé (dégâts,
#    effets, plafond d'esquive, classes…) et le DLC ajoute sa propre
#    Malédiction, calculée sur le prix de l'arme.
#  - Stade 5 : la fiche telle quelle, sans malédiction.
const STADE_APAISE = 5


# Cette arme est-elle la hache (n'importe quel stade) ?
static func est_hache(arme) -> bool:
	return arme is WeaponData and arme.weapon_id == ID_HACHE


# La hache peut-elle être MÉCANISÉE (DLC Primal Dread) ? Seulement au dernier
# stade (apaisée, donc plus maudite). Mêmes règles que le bouton du jeu
# (should_show_meca_upgrade de ui/menus/shop/item_popup.gd), mais avec l'arme
# reçue en paramètre : le panneau pose parfois la question AVANT d'avoir
# rangé l'arme dans sa variable _item_data.
#   - arme pas maudite ni mutante (ItemService.can_weapon_be_mechanized) ;
#   - DLC actif ;
#   - assez de pièces méca, ou déjà mécanisée (le jeu montre alors le
#     bouton, en rouge s'il manque des pièces).
static func mecanisable(arme, player_index: int) -> bool:
	if not est_hache(arme) or stade(arme) < STADE_APAISE:
		return false
	if not ItemService.can_weapon_be_mechanized(arme):
		return false
	if not "primal_dread" in ProgressData.active_update_data:
		return false
	var dlc = ItemService.get_dlc_data_by_id("primal_dread")
	if dlc == null:
		return false
	var cout: int = dlc.get_meca_upgrade_cost(arme)
	if cout <= 0:
		return false
	return arme.is_meca or RunData.get_player_meca_parts(player_index) >= cout


# La hache du joueur (null s'il ne l'a pas)
static func hache(player_index: int):
	var i = indice_hache(player_index)
	return RunData.get_player_weapons_ref(player_index)[i] if i >= 0 else null


# La fiche du stade suivant (null au dernier stade ou sans hache). C'est la
# fiche « propre » : au stade 5, la malédiction n'est tirée qu'à l'évolution.
static func fiche_suivante(player_index: int):
	var arme = hache(player_index)
	if arme == null:
		return null
	var s = stade(arme)
	if s < 1 or s >= STADES.size():
		return null
	return load(DOSSIER + STADES[s])


# Indice de la hache dans la liste des armes du joueur (-1 si absente)
static func indice_hache(player_index: int) -> int:
	var armes = RunData.get_player_weapons_ref(player_index)
	for i in armes.size():
		if est_hache(armes[i]):
			return i
	return -1


# « weapon_ethbk_soulreaver_3 » -> 3
static func stade(arme) -> int:
	return int(arme.my_id.trim_prefix(ID_HACHE + "_"))


# ÂMES absorbées par la hache : le vol de vie du Berserker ne le soigne
# pas, chaque PV qu'il aurait rendu devient une âme (extensions/player.gd).
# Le total ne redescend jamais (pas remis à zéro à l'évolution) : les seuils
# SEUILS_AMES sont des totaux.
# Rangées sur RunData (le singleton de la partie, qui survit d'une vague à
# l'autre) avec set_meta : une case par joueur. Remises à zéro au début de
# la vague 1 (nouvelle partie ou « Recommencer »).
# Limite connue : une partie quittée puis reprise repart à 0 âme (les
# « meta » ne sont pas dans la sauvegarde du jeu).
const META_AMES = "ethbk_ames"


static func ames(player_index: int) -> int:
	if not RunData.has_meta(META_AMES):
		return 0
	return int(RunData.get_meta(META_AMES)[player_index])


# 28/11 : les âmes au-delà du seuil sont GARDÉES (ex. 54 / 40) : elles
# comptent pour le stade suivant (les seuils sont des totaux).
static func ajouter_ames(player_index: int, nombre: int) -> void:
	var t = RunData.get_meta(META_AMES) if RunData.has_meta(META_AMES) else [0, 0, 0, 0]
	t[player_index] += nombre
	RunData.set_meta(META_AMES, t)


static func remettre_ames_a_zero(player_index: int) -> void:
	var t = RunData.get_meta(META_AMES) if RunData.has_meta(META_AMES) else [0, 0, 0, 0]
	t[player_index] = 0
	RunData.set_meta(META_AMES, t)


# DETTE DE SANG (28/11, à tester) : un coup qui devrait tuer le Berserker
# (stades 1-4) ne le tue pas. Il garde ses PV, et ce qui dépasse (au moins 1)
# s'ajoute à la morsure de fin de vague : « c'est le démon qui décide si
# vous vivez ou mourez ». Rangée comme les âmes (meta sur RunData, une case
# par joueur). Remise à zéro au début de chaque vague (extensions/player.gd)
# et après la morsure (content/morsure/ethbk_morsure.gd).
const META_DETTE = "ethbk_dette"


static func dette(player_index: int) -> int:
	if not RunData.has_meta(META_DETTE):
		return 0
	return int(RunData.get_meta(META_DETTE)[player_index])


static func ajouter_dette(player_index: int, nombre: int) -> void:
	var t = RunData.get_meta(META_DETTE) if RunData.has_meta(META_DETTE) else [0, 0, 0, 0]
	t[player_index] += nombre
	RunData.set_meta(META_DETTE, t)


static func remettre_dette_a_zero(player_index: int) -> void:
	var t = RunData.get_meta(META_DETTE) if RunData.has_meta(META_DETTE) else [0, 0, 0, 0]
	t[player_index] = 0
	RunData.set_meta(META_DETTE, t)


# Part de la jauge remplie (0 à 1) : entre le seuil du stade actuel et celui
# du stade suivant (stade 1 : de 0 à 50 ; stade 2 : de 50 à 150…)
static func part_vers_seuil(player_index: int) -> float:
	var arme = hache(player_index)
	if arme == null:
		return 0.0
	var s = stade(arme)
	if s >= STADES.size():
		return 1.0
	var bas = 0.0 if s <= 1 else float(SEUILS_AMES[min(s - 2, SEUILS_AMES.size() - 1)])
	var haut = float(SEUILS_AMES[min(s - 1, SEUILS_AMES.size() - 1)])
	return clamp((ames(player_index) - bas) / max(1.0, haut - bas), 0.0, 1.0)


# Où en est la hache de ce joueur, pour l'affichage d'un bouton :
#   a_hache  : le joueur a la hache
#   dernier  : déjà au dernier stade (plus rien à faire évoluer)
#   ames, seuil : pour le texte « âmes / seuil »
#   pret     : assez d'âmes (le texte devient « Évolution »)
#   possible : le bouton est utilisable (pret, ou version de test)
#   prix     : PV max à payer pour évoluer
#   manque   : âmes qui manquent pour le seuil (0 si pret)
#   surplus  : âmes EN TROP au-delà du seuil (0 s'il en manque)
#   paye_ames: âmes en trop qui paient le prix (28/11, idée d'Ethinil :
#              1 âme en trop = 1 PV Max de moins à payer ; ce qui dépasse le
#              prix reste stocké pour le stade suivant)
#   total    : PV Max qu'on paie vraiment = prix - paye_ames + manque
#              (« Compléter » : 1 âme manquante = 1 PV Max, sans limite)
#   prochaine : PV Max que la morsure prendra à la fin de la PROCHAINE
#              vague (0 si on évolue vers le stade apaisé : plus de morsure)
#   mortel   : payer « total » tuerait le joueur
#   bloque   : il ne resterait pas de quoi survivre à la prochaine morsure
#              (règle d'Ethinil : on ne peut évoluer, ou compléter, que si
#              PV Max > total + prochaine)
#   possible : le bouton est utilisable (des âmes, assez ou à compléter, ET
#              la règle ci-dessus respectée)
static func etat(player_index: int) -> Dictionary:
	var e = {"a_hache": false, "dernier": false, "ames": 0, "seuil": 0, "pret": false, "possible": false, "prix": 0, "mortel": false,
		"manque": 0, "surplus": 0, "paye_ames": 0, "total": 0, "prochaine": 0, "bloque": false}
	var i = indice_hache(player_index)
	if i < 0:
		return e
	e.a_hache = true
	var s = stade(RunData.get_player_weapons_ref(player_index)[i])
	if s >= STADES.size():
		e.dernier = true
		return e
	e.seuil = SEUILS_AMES[min(s - 1, SEUILS_AMES.size() - 1)]
	e.ames = ames(player_index)
	e.pret = e.ames >= e.seuil
	e.manque = 0 if (e.pret or TEST_SANS_AMES) else e.seuil - e.ames
	e.prix = PRIX_PV_MAX[min(s - 1, PRIX_PV_MAX.size() - 1)]
	e.surplus = int(max(0, e.ames - e.seuil))
	e.paye_ames = int(min(e.surplus, e.prix))
	e.total = e.prix - e.paye_ames + e.manque
	# Dans la boutique après la vague N, la prochaine vague est N + 1 et la
	# morsure se calcule avec le stade APRÈS l'évolution (extensions/main.gd)
	e.prochaine = prix_morsure(RunData.current_wave + 1, s + 1)
	var pv = RunData.get_player_max_health(player_index)
	e.mortel = e.total >= pv
	# 28/11 : plus de « prudence » (la prochaine morsure n'est plus comptée) :
	# le joueur décide s'il prend le risque. Seul un paiement qui tue tout de
	# suite est refusé.
	e.bloque = false
	e.possible = not e.mortel and not e.bloque
	return e


# Texte du bouton : « Évolution » ou « âmes / seuil »
static func texte(e: Dictionary) -> String:
	if e.pret or e.dernier:
		return TranslationServer.translate("ETHBK_EVOLUTION")
	return str(e.ames) + " / " + str(e.seuil)


# CE QU'ON VOIT = CE QU'ON PERD (19/12, choix d'Ethinil).
# Le jeu calcule les PV Max affichés = PV Max « de base » × le gain de PV Max
# (RunData.get_stat : effets × get_stat_gain ; le Berserker a +x % de gain
# par vague). Retirer 161 « de base » avec +50 % de gain fait perdre 241 PV
# Max affichés : on mangeait le capital ET ses intérêts.
# On divise donc par le gain : pour perdre 161 affichés, on retire
# 161 / 1,5 ≈ 107 de base. Sert à la morsure et au prix de l'évolution.
static func pv_max_de_base(player_index: int, montant: int) -> int:
	if montant <= 0:
		return 0
	var gain = RunData.get_stat_gain(Keys.stat_max_hp_hash, player_index)
	if gain <= 0.01:
		return montant
	return int(max(1, round(montant / gain)))


# LA MORSURE de fin de vague (20/12, 6e essai) : vague × un
# multiplicateur par stade, arrondi au-dessus.
#   T1 : ×0,75   T2 : ×1   T3 : ×2,25   T4 : ×3   (apaisée : 0)
# Ex. vague 20 : 15 / 20 / 45 / 60.
# Essais d'avant : [3, 4, 8, 10] (19/12 soir : T3 ×2, T4 ×2,5), puis
# [4, 5, 7, 8] (vague 20 : 20 / 25 / 35 / 40), puis
# vague × (1 + stade/4), vague × stade (trop violent), vague × 1,stade.
# Les multiplicateurs sont en QUARTS (3 = ×0,75, 4 = ×1…) pour calculer en
# entiers : arrondi au-dessus de a / 4 = (a + 3) / 4.
const MORSURE_QUARTS = [3, 4, 9, 12]


static func prix_morsure(vague: int, s: int) -> int:
	if s >= STADE_APAISE or s < 1:
		return 0
	var quarts = MORSURE_QUARTS[min(s, MORSURE_QUARTS.size()) - 1]
	return (vague * quarts + 3) / 4


# Remplace la hache du joueur par celle du stade suivant. Même méthode que
# la mécanisation du DLC (_on_item_meca_upgrade_selected) : on retire
# l'ancienne arme, on ajoute la nouvelle à la même place, puis on met
# l'affichage à jour. « boutique » = la boutique solo ou coop (elles ont
# les mêmes fonctions, héritées de base_shop.gd). Renvoie la nouvelle arme
# (null si rien n'a changé).
static func evoluer(boutique, player_index: int):
	var i = indice_hache(player_index)
	if i < 0:
		return null
	var e = etat(player_index)
	if not e.possible or e.mortel or e.bloque:
		return null
	var armes = RunData.get_player_weapons_ref(player_index)
	var ancienne = armes[i]
	var s = stade(ancienne)
	if s < 1 or s >= STADES.size():
		return null
	# Compléter : les âmes manquantes, payées en PV Max avec le prix (plus
	# bas). On les ajoute AVANT de changer d'arme : le plafond des âmes est
	# celui du stade actuel.
	if e.manque > 0:
		ajouter_ames(player_index, e.manque)
	# Payer avec les âmes en trop : elles sont DÉPENSÉES (retirées du compte) ;
	# celles qui dépassent le prix restent, pour le stade suivant
	if e.paye_ames > 0:
		ajouter_ames(player_index, -e.paye_ames)
	# La fiche du stade suivant, maudite avec le MÊME tirage que celui
	# affiché dans la fenêtre (PV restants)
	var fiche = fiche_preparee(player_index, s)
	oublier_fiche_preparee(player_index)

	# 1) Les données de la partie (RunData) : effets et classes recalculés
	#    par remove_weapon / add_weapon
	var valeur_suivie = RunData.remove_weapon(ancienne, player_index)
	var nouvelle = RunData.add_weapon(fiche, player_index)
	armes.erase(nouvelle)
	armes.insert(min(i, armes.size()), nouvelle)
	nouvelle.tracked_value = valeur_suivie
	nouvelle.dmg_dealt_last_wave = ancienne.dmg_dealt_last_wave
	# Le prix : des PV max en moins, comme une boutique payée en PV
	# (RunData.remove_currency du jeu fait pareil avec hp_shop). Rien si les
	# âmes en trop ont tout payé.
	if e.total > 0:
		RunData.remove_stat(Keys.stat_max_hp_hash, pv_max_de_base(player_index, e.total), player_index)

	# 2) L'affichage de la boutique de CE joueur
	var elements = boutique._get_gear_container(player_index).weapons_container._elements
	boutique._remove_weapon_element(elements, ancienne)
	elements.add_element(nouvelle, false, false)
	boutique._update_stats(player_index)
	boutique._get_shop_items_container(player_index).reload_shop_items()
	SoundManager.play(Utils.get_rand_element(boutique.combine_sounds), 0, 0.1, true)
	# Lot B : la hache-démon apaisée (stade 5) = quête accomplie (objectif
	# « Custom » du mod Ethinil-Quests : c'est nous qui le disons)
	if s + 1 == STADE_APAISE:
		ETHBK_QUETES.accomplir(player_index, boutique)
	return nouvelle


# -----------------------------------------------------------------------------
#  LA FICHE DU STADE SUIVANT, TIRÉE UNE SEULE FOIS
#  La malédiction est tirée au hasard (des classes en plus, parfois des PV).
#  Pour annoncer les PV restants AVANT d'évoluer, la fenêtre a besoin de la
#  vraie fiche : on la tire une fois, on la garde (méta de RunData), et
#  evoluer() utilise ensuite la même.
# -----------------------------------------------------------------------------

const META_FICHES = "ethbk_fiches_preparees"


# s = le stade ACTUEL ; STADES[s] = la fiche du suivant (la liste commence à 0)
static func fiche_preparee(player_index: int, s: int):
	var t = RunData.get_meta(META_FICHES) if RunData.has_meta(META_FICHES) else {}
	var deja = t.get(player_index)
	if deja != null and deja[0] == s:
		return deja[1]
	var fiche = load(DOSSIER + STADES[s])
	# Stades 2 à 4 : maudite comme une arme du DLC ; stade 5 : apaisée
	if s + 1 < STADE_APAISE:
		fiche = maudire(fiche, player_index)
	t[player_index] = [s, fiche]
	RunData.set_meta(META_FICHES, t)
	return fiche


static func oublier_fiche_preparee(player_index: int) -> void:
	if RunData.has_meta(META_FICHES):
		RunData.get_meta(META_FICHES).erase(player_index)


# -----------------------------------------------------------------------------
#  LES PV MAX APRÈS L'ÉVOLUTION, tout compris : le prix, les classes de la
#  nouvelle hache (et leurs bonus), le prêt de Légendaire, le % de gain de
#  PV max, nos bonus par vague (comptés pour la PROCHAINE vague)…
#  Plutôt que de refaire tous les calculs du jeu (et de se tromper), on
#  ESSAIE pour de vrai : on échange les deux haches dans les données, on
#  paie, on lit les PV max comme le jeu, puis on remet TOUT comme avant.
#  Rien n'est affiché entre les deux : tout se passe dans la même image.
#  (Unity : comme sauvegarder un état, simuler, puis le restaurer.)
# -----------------------------------------------------------------------------

static func pv_apres_evolution(player_index: int, e: Dictionary) -> int:
	var i = indice_hache(player_index)
	var pd = RunData.players_data[player_index]
	if i < 0:
		return RunData.get_player_max_health(player_index)
	var armes = pd.weapons
	var ancienne = armes[i]
	var s = stade(ancienne)
	if s < 1 or s >= STADES.size():
		return RunData.get_player_max_health(player_index)
	# Ce que fait add_weapon (extensions/run_data.gd) à la hache
	var nouvelle = avec_pret_exact(fiche_preparee(player_index, s))

	# 1) La photo de tout ce qui va bouger
	var effets: Dictionary = pd.effects
	var photo = _photo(effets)
	var sets = pd.active_sets.duplicate()
	var listes = {}
	for nom in ["active_set_effects", "unique_effects", "additional_weapon_effects", "tier_iv_weapon_effects", "tier_i_weapon_effects"]:
		listes[nom] = pd.get(nom).duplicate()

	# 2) L'essai : mêmes étapes que remove_weapon + add_weapon du jeu, puis
	#    le prix (sans les signaux ni les compteurs d'objets)
	RunData.unapply_item_effects(ancienne, player_index)
	armes[i] = nouvelle
	RunData.apply_item_effects(nouvelle, player_index)
	RunData.update_sets(player_index)
	RunData.update_item_related_effects(player_index)
	LinkedStats.reset_player(player_index)
	effets[Keys.stat_max_hp_hash] -= pv_max_de_base(player_index, e.total)
	# Au début de la PROCHAINE vague : dans la boutique après la vague N,
	# current_wave vaut encore N. Les bonus « par vague » (gain de PV max)
	# auront grimpé d'un cran.
	var vague = RunData.current_wave
	RunData.current_wave = vague + 1
	Utils.reset_stat_cache(player_index)
	var pv = RunData.get_player_max_health(player_index)
	RunData.current_wave = vague

	# 3) Tout remettre comme avant
	armes[i] = ancienne
	_remettre(effets, photo)
	pd.active_sets.clear()
	for cle in sets:
		pd.active_sets[cle] = sets[cle]
	for nom in listes:
		var liste = pd.get(nom)
		liste.clear()
		liste.append_array(listes[nom])
	LinkedStats.reset_player(player_index)
	Utils.reset_stat_cache(player_index)
	return pv


# Les effets du joueur : un dictionnaire dont certaines valeurs sont des
# listes ou des dictionnaires, modifiés SUR PLACE par les effets. On garde
# les originaux (d'autres objets peuvent les tenir) ET une copie profonde de
# leur contenu, pour les remplir à nouveau à l'identique.
static func _photo(d: Dictionary) -> Array:
	return [d.duplicate(), d.duplicate(true)]


static func _remettre(d: Dictionary, photo: Array) -> void:
	var originaux = photo[0]
	var copies = photo[1]
	for cle in d.keys():
		if not originaux.has(cle):
			d.erase(cle)
	for cle in originaux:
		var v = originaux[cle]
		if v is Array:
			v.clear()
			v.append_array(copies[cle])
			d[cle] = v
		elif v is Dictionary:
			v.clear()
			for k in copies[cle]:
				v[k] = copies[cle][k]
			d[cle] = v
		else:
			d[cle] = copies[cle]


# Maudit une fiche de la hache-démon avec la vraie fonction du DLC, réglages
# normaux du jeu (hasard + vagues), comme une arme maudite de la boutique.
# Sans le DLC, la fiche reste telle quelle.
static func maudire(fiche, player_index: int):
	var dlc = ItemService.get_dlc_data_by_id("abyssal_terrors")
	if dlc == null:
		return fiche
	return dlc.curse_item(fiche, player_index)


# PRÊT DE LA HACHE-DÉMON : « Légendaire » ne diminue pas les PV Max (Pacte).
# La classe Légendaire du jeu retire 20 / 40 / 60 / 80 / 100 PV Max selon
# le nombre d'armes comptées (2 à 6). La hache-démon a un effet caché
# (« _pret.tres » : stat_max_hp, texte [EMPTY]) qui rend exactement ce que
# Légendaire retire. Comme la malédiction renforce le nombre de classes au
# hasard (« +1 arme » peut devenir +2…), on RECALCULE ce prêt à chaque fois
# que la hache entre dans l'inventaire (extensions/run_data.gd, add_weapon) :
# on lit le compteur de classes de CETTE hache, puis le malus Légendaire
# correspondant dans les données du jeu (set_legendary).
static func avec_pret_exact(arme):
	arme = classes_fixes(arme)
	var nombre = 1
	for e in arme.effects:
		if e.key == "weapon_set_bonus":
			nombre += int(e.value)
	var malus = 0
	if nombre >= 2:
		for classe in arme.sets:
			if classe.my_id == "set_legendary":
				var palier = classe.set_bonuses[int(min(nombre, classe.set_bonuses.size() + 1)) - 2]
				for bonus in palier:
					if bonus.key == "stat_max_hp":
						malus += int(bonus.value)
	var copie = arme.duplicate()
	var effets = []
	for e in arme.effects:
		if e.key == "stat_max_hp" and e.text_key == "[EMPTY]":
			var pret = e.duplicate()
			pret.value = -malus
			effets.append(pret)
		else:
			effets.append(e)
	copie.effects = effets
	return copie


# CLASSES FIXES (27/11) : la malédiction du DLC renforce TOUS les bonus
# d'une arme, y compris « compte pour N armes de plus » (weapon_set_bonus) :
# 2 devenait 4 au T2 (d'où « Lame (5) »). Décision d'Ethinil : le nombre de
# classes ne dépend que du stade (T1 : 2, T2 : 3 … T5 : 6). On remet donc
# la valeur de la fiche d'origine (non maudite) du même stade.
static func classes_fixes(arme):
	var s = stade(arme)
	if s < 1 or s > STADES.size():
		return arme
	var origine = load(DOSSIER + STADES[s - 1])
	var base = -1
	for e in origine.effects:
		if e.key == "weapon_set_bonus":
			base = int(e.value)
	if base < 0:
		return arme
	var copie = arme.duplicate()
	var effets = []
	for e in arme.effects:
		if e.key == "weapon_set_bonus" and int(e.value) != base:
			var fixe = e.duplicate()
			fixe.value = base
			effets.append(fixe)
		else:
			effets.append(e)
	copie.effects = effets
	return copie


# Somme des valeurs des effets « cle » d'une arme (ex. "stat_curse")
static func valeur_effet(arme, cle: String) -> float:
	var total = 0.0
	for effet in arme.effects:
		if effet.key == cle:
			total += effet.value
	return total
