extends "res://main.gd"

# =============================================================================
#  La scène de combat (main), pour le Berserker : la MORSURE de fin de vague.
#
#  Quand le chrono tombe à 0, le jeu appelle _on_WaveTimer_timeout. C'est
#  là, AVANT que le jeu décide si la partie est gagnée ou perdue
#  (clean_up_room -> _set_run_states), que la hache-démon se paie en PV Max :
#  vague × 1,stade, arrondi au-dessus (ETHBK_EVOLUTION.prix_morsure). Elle
#  peut donc tuer même à la vague 20, avant la victoire.
#
#  1. On liste les Berserker vivants dont la hache-démon n'est pas encore
#     apaisée (stade 5 = plus de morsure). En coop, tous en même temps.
#  2. Ceux que la morsure va TUER (PV Max <= N) sont mordus tout de suite,
#     jeu en pause, AVANT que le jeu décide gagné / perdu : leur mort compte
#     (même à la vague 20). Puis on les tue par la fonction normale du jeu
#     (player.die()). S'il n'y a plus personne, le jeu a déjà terminé la
#     partie tout seul (_on_player_died -> clean_up_room) : on s'arrête là.
#  3. Sinon, le jeu fait sa fin de vague normale (« . ») et les autres sont
#     mordus PENDANT LA RÉCOLTE (matériaux, caisses, fruits qui volent vers
#     eux), sans pause, un court instant après.
#  4. Le chrono de fin de vague (EndWaveTimer, 2 s) lance ensuite les
#     améliorations ou la boutique : si la morsure n'est pas finie, on
#     l'attend (_on_EndWaveTimer_timeout).
#
#  Godot : « yield(objet, "signal") » met la fonction en attente jusqu'au
#  signal, puis la reprend à cette ligne (Unity : une coroutine qui attend).
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const ETHBK_MORSURE = preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_morsure.gd")


# Délai entre le début de la récolte et la morsure (secondes)
const ETHBK_DELAI_MORSURE = 0.3

var ethbk_morsure_en_cours = null

# La jauge d'âmes (réglages Inspecteur) : avant le lot B elle faisait partie
# de la transformation (la rage) du Berserker. La hache-démon étant
# maintenant une QUÊTE que n'importe quelle patate peut prendre, on crée la
# jauge nous-mêmes pour chaque porteur de la hache, avec le même système
# d'indicateurs que Transformations (creer_noeud / init / ajouter_a_la_scene).
const ETHBK_JAUGE_AMES = "res://mods-unpacked/Ethinil-Berserker/content/characters/berserker/transformation/berserker_jauge_ames.tres"


# Godot 3 : le _ready du jeu (et de Transformations) est appelé d'abord,
# puis le nôtre (pas de « . »). « call_deferred » : à la fin de l'image, quand
# les joueurs et l'interface sont prêts.
func _ready() -> void:
	call_deferred("ethbk_creer_jauges_ames")
	call_deferred("ethbk_poser_filtre")


# ------------------------------------------------------------ LE FILTRE ---
# Un filtre rouge sur le terrain, comme au cinéma, avec des TACHES DE SANG sur
# les bords de l'écran, de plus en plus forts selon le stade de la
# hache-démon. Hache apaisée (stade 5) : plus de filtre.
#
# C'est le mod Interlude qui dessine (son filtre plein écran : la teinte TINT
# + l'effet Blood, voir Ethinil-Interlude/content/ethin_filtre.gd). Nous, on
# choisit juste QUEL filtre : un .tres par stade dans content/filtres/, à
# régler dans l'Inspecteur (couleur, force des taches…).
# Le filtre est gardé d'une vague à l'autre par Interlude ; on le repose
# quand même à chaque vague : le stade a pu changer dans la boutique, et un
# « Continuer » le perd.
# En coop : le porteur le plus maudit décide.

const ETHBK_ETHIN = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")
const ETHBK_DOSSIER_FILTRES = "res://mods-unpacked/Ethinil-Berserker/content/filtres/"
const ETHBK_INTRO = "res://mods-unpacked/Ethinil-Berserker/content/intro/ethbk_intro.tres"


func ethbk_poser_filtre() -> void:
	var avec_hache = false
	var stade_max = 0
	for p in RunData.get_player_count():
		var arme = ETHBK_EVOLUTION.hache(p)
		if arme == null:
			continue
		avec_hache = true
		var s = ETHBK_EVOLUTION.stade(arme)
		if s < ETHBK_EVOLUTION.STADE_APAISE:
			stade_max = int(max(stade_max, s))
	# Personne n'a la hache : ce n'est pas notre partie, on ne touche à rien
	if not avec_hache:
		return
	# L'intro de la hache va se jouer : c'est elle qui fait monter le filtre
	# (étape « changer de filtre », Keep After Interlude coché)
	for interlude in ETHBK_ETHIN.a_jouer(RunData.current_wave, RunData.retries):
		if interlude.resource_path == ETHBK_INTRO:
			return
	if stade_max <= 0:
		# Toutes les haches apaisées : on retire le filtre, s'il est à nous
		var actuel = ETHBK_ETHIN.filtre_actuel()
		if actuel != null and actuel.resource_path.begins_with(ETHBK_DOSSIER_FILTRES):
			ETHBK_ETHIN.retirer_filtre(1.0)
		return
	var filtre = load(ETHBK_DOSSIER_FILTRES + "ethbk_filtre_stade_%d.tres" % min(stade_max, 4))
	# Déjà le bon (remis par Interlude au début de la vague) : rien à faire
	if ETHBK_ETHIN.filtre_actuel() != filtre:
		ETHBK_ETHIN.poser_filtre(filtre, 0.0)


func ethbk_creer_jauges_ames() -> void:
	var reglages = load(ETHBK_JAUGE_AMES)
	for p in RunData.get_player_count():
		if ETHBK_EVOLUTION.hache(p) == null:
			continue
		var noeud = reglages.creer_noeud()
		noeud.init(self, p, reglages)
		if noeud.has_method("ajouter_a_la_scene"):
			noeud.ajouter_a_la_scene()
		else:
			$UI.add_child_below_node(_hud, noeud)


func _on_WaveTimer_timeout() -> void:
	var mortels = []
	var autres = []
	for v in ethbk_victimes():
		if v.mortel:
			mortels.append(v)
		else:
			autres.append(v)

	if not mortels.empty():
		var morsure = ethbk_lancer_morsure(mortels, true)
		yield(morsure, "finie")
		for v in mortels:
			if is_instance_valid(v.player) and not v.player.dead:
				v.player.die()
		if _get_live_players().empty():
			return

	._on_WaveTimer_timeout()

	if not autres.empty():
		yield(get_tree().create_timer(ETHBK_DELAI_MORSURE), "timeout")
		ethbk_morsure_en_cours = ethbk_lancer_morsure(autres, false)
		yield(ethbk_morsure_en_cours, "finie")
		ethbk_morsure_en_cours = null


# Avant les améliorations / la boutique : on attend la fin de la morsure
func _on_EndWaveTimer_timeout() -> void:
	if ethbk_morsure_en_cours != null and is_instance_valid(ethbk_morsure_en_cours):
		yield(ethbk_morsure_en_cours, "finie")
	._on_EndWaveTimer_timeout()


func ethbk_lancer_morsure(victimes: Array, avec_pause: bool):
	var morsure = ETHBK_MORSURE.new()
	morsure.init(self, victimes, avec_pause)
	$UI.add_child(morsure)
	return morsure


# Les porteurs vivants de la hache-démon (quête du mod Berserker, n'importe
# quel perso), avec ce qu'elle va leur prendre
func ethbk_victimes() -> Array:
	var liste = []
	for p in RunData.get_player_count():
		if ETHBK_EVOLUTION.hache(p) == null or p >= _players.size():
			continue
		var joueur = _players[p]
		if joueur == null or not is_instance_valid(joueur) or joueur.dead:
			continue
		# Hache-démon apaisée (dernier stade) : la malédiction est levée, elle
		# ne mord plus
		if ETHBK_EVOLUTION.etat(p).dernier:
			continue
		var avant = joueur.max_stats.health
		# La morsure (vague × 1,stade), plus la DETTE DE SANG de la vague (les
		# coups mortels absorbés, extensions/player.gd)
		var stade = ETHBK_EVOLUTION.stade(ETHBK_EVOLUTION.hache(p))
		var prix = ETHBK_EVOLUTION.prix_morsure(RunData.current_wave, stade) + ETHBK_EVOLUTION.dette(p)
		liste.append({
			"p": p,
			"player": joueur,
			"prix": prix,
			"avant": avant,
			# Décision d'Ethinil : PV Max inférieurs ou égaux à N = mort
			"mortel": avant <= prix,
		})
	return liste
