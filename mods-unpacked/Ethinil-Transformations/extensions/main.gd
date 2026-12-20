extends "res://main.gd"

# =============================================================================
#  Le MOTEUR de la bibliothèque Transformations (extension de main.gd).
#
#  main.gd est le script de la scène de combat ; le jeu recrée cette scène à
#  chaque vague. On reprend 4 moments :
#    - les patates viennent d'apparaître  -> événement "debut_vague"
#    - la moitié de la vague              -> événement "mi_vague"
#    - le chrono arrive à 0               -> événement "fin_vague"
#    - la scène est détruite              -> sécurité : on annule les bonus
#  À chaque événement, on demande à chaque déclencheur « c'est le moment ? ».
#
#  Ce qui doit survivre d'une vague à l'autre (jauges, transformation
#  reportée…) est rangé dans une « mémoire » accrochée à RunData (le
#  singleton de la partie, qui lui ne disparaît pas entre les vagues).
#
#  Signaux, pour que les autres mods réagissent sans toucher au moteur :
#    ethtr_transformation_commencee(player_index, nom)
#    ethtr_transformation_finie(player_index, nom)
#  (Unity : l'équivalent d'un UnityEvent / event C#.)
# =============================================================================

signal ethtr_transformation_commencee(player_index, nom)
signal ethtr_transformation_finie(player_index, nom)

const ETHTR_EFFET = preload("res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_transformation.gd")
const ETHTR_LECTEUR = preload("res://mods-unpacked/Ethinil-Transformations/content/cinematique/ethtr_lecteur_cinematique.gd")

# Le « post-it » posé sur la patate transformée (lu par les armes et objets)
const ETHTR_POST_IT = "ethinil_transformation"
# Nom de la mémoire accrochée à RunData
const ETHTR_MEMOIRE = "ethtr_memoire"
# Délai avant une transformation de début de vague (le temps que tout soit prêt)
const ETHTR_DELAI_DEBUT = 0.6
# Paliers gardés en boutique (14/12) : numéro du palier dont les effets de
# forme sont DÉJÀ dans les stats du joueur. Rangé parmi ses effets, donc
# sauvegardé avec la partie (voir ethtr_palier_en_fiche)
const ETHTR_CLE_PALIER_FICHE = "ethtr_palier_en_fiche"

# Pour CETTE vague : player_index -> { effet, memoire, transforme }
var _ethtr_etats: Dictionary = {}
# true si au moins un déclencheur a besoin du temps (jauge qui se remplit)
var _ethtr_temps_utile: bool = false


# -----------------------------------------------------------------------------
#  Les 4 moments de la vague
# -----------------------------------------------------------------------------

func _on_EntitySpawner_players_spawned(players: Array) -> void:
	._on_EntitySpawner_players_spawned(players)
	_ethtr_debut_vague()


func _on_HalfWaveTimer_timeout() -> void:
	# D'abord ce que fait le jeu (Cyborg, chrono bleu ciel…)
	._on_HalfWaveTimer_timeout()
	_ethtr_evenement("mi_vague")


func _on_WaveTimer_timeout() -> void:
	_ethtr_evenement("fin_vague")
	# Paliers qu'on ne garde pas d'une vague à l'autre (Keep Between Waves
	# décoché, ex. la Rage et la Fatigue du Berserker) : retour à la forme
	# humaine DÈS la fin du chrono (27/11). Avant, on attendait de quitter la
	# scène : pendant la récolte et l'écran des améliorations, les stats
	# affichées étaient encore celles de la rage ou de la fatigue.
	var retour = []
	var zeros = []
	for player_index in _ethtr_etats:
		var atteint = ethtr_palier_atteint(player_index)
		if atteint != null and not atteint.keep_between_waves:
			retour.append(player_index)
			zeros.append(0)
	if not retour.empty():
		_ethtr_aller_aux_paliers(retour, zeros, false)
	# Ceux qui sont encore transformés le resteront à la vague suivante
	for player_index in _ethtr_etats:
		var e = _ethtr_etats[player_index]
		e.memoire.reste_transforme = e.transforme
	._on_WaveTimer_timeout()


# Sécurité : on quitte la scène (fin de vague, mort, retour au menu…). Les
# bonus de stats sont rangés dans RunData, qui ne disparaît PAS avec la
# scène : il faut les retirer ici, sinon ils resteraient pour toujours.
func _exit_tree() -> void:
	for player_index in _ethtr_etats:
		var e = _ethtr_etats[player_index]
		if e.palier_applique > 0:
			var p = e.palier_applique
			e.palier_applique = 0
			if RunData.players_data.size() <= player_index or RunData.players_data[player_index] != e.partie:
				continue
			var palier = e.effet.tiers[p - 1]
			if palier.keep_between_waves:
				# Palier gardé (14/12) : ses stats RESTENT pendant la boutique
				# (fiche, dégâts affichés, Chance du tirage des objets). On ne
				# retire que les effets de forme qui ne doivent pas y rester ;
				# le numéro du palier reste noté dans la fiche du joueur.
				palier.formes_retirer(player_index, _ethtr_joueur_brut(player_index), true)
			else:
				# Palier qu'on ne garde pas : tout est retiré, comme avant
				palier.formes_retirer(player_index, _ethtr_joueur_brut(player_index))
				ethtr_noter_palier_en_fiche(player_index, 0)
			continue
		if e.transforme:
			e.transforme = false
			# « Recommencer » : le jeu remet la partie à zéro (RunData.reset)
			# AVANT de fermer cette scène. Les fiches des joueurs sont alors
			# toutes neuves : il ne faut surtout pas y « retirer la forme »
			# (on y remettrait les armes et les stats de l'ancienne partie).
			if RunData.players_data.size() <= player_index or RunData.players_data[player_index] != e.partie:
				continue
			e.effet.formes_retirer(player_index, _ethtr_joueur_brut(player_index))
			e.effet.detransformer(player_index)


# ATTENTION (Godot 3) : _ready, _process, _exit_tree… sont des fonctions
# « automatiques » : Godot appelle lui-même celle de CHAQUE script de la
# chaîne (main.gd, puis chaque extension). Il ne faut donc PAS écrire
# ._process(delta) ici, sinon celle du jeu tournerait deux fois.
# (Pour les fonctions ordinaires, comme _on_WaveTimer_timeout, c'est
# l'inverse : il FAUT appeler la version du jeu avec le point.)
func _process(delta: float) -> void:
	if not _ethtr_temps_utile:
		return
	# Le temps ne compte que pendant la vague : pas avant que le chrono parte,
	# ni après qu'il soit arrivé à 0 (les secondes où on ramasse les derniers
	# matériaux). Sinon chaque vague ajouterait une seconde « fantôme ».
	if _wave_timer.is_stopped() or _wave_timer.time_left <= 0.0:
		return
	var a_transformer = []
	var a_quitter = []
	for player_index in _ethtr_etats:
		var e = _ethtr_etats[player_index]
		# Pendant la forme, le « Trigger » peut avancer en coulisse (ex. la
		# lune du Loup-garou, « Fill While Transformed »)
		if e.transforme and e.effet.tiers.empty() and e.effet.trigger != null:
			e.effet.trigger.temps_pendant_forme(delta, e.memoire.trigger, _ethtr_contexte(player_index))
		var d = _ethtr_declencheur_actif(e)
		if d == null or not d.a_besoin_du_temps():
			continue
		var cle = _ethtr_cle(e)
		if d.temps(delta, e.memoire[cle], _ethtr_contexte(player_index)):
			if _ethtr_sortie_de_palier(e):
				a_quitter.append(player_index)
			elif e.transforme:
				_ethtr_retour(player_index)
			else:
				a_transformer.append(player_index)
	if not a_quitter.empty():
		_ethtr_quitter_paliers(a_quitter)
	if not a_transformer.empty():
		_ethtr_demander(a_transformer)


# -----------------------------------------------------------------------------
#  Début de vague
# -----------------------------------------------------------------------------

func _ethtr_debut_vague() -> void:
	var memoire = _ethtr_memoire()
	var au_debut = []
	var paliers_debut = []
	for player_index in RunData.get_player_count():
		var effet = ethtr_effet(player_index)
		if effet == null:
			continue
		if not memoire.joueurs.has(player_index):
			memoire.joueurs[player_index] = {
				"trigger": {}, "return_trigger": {},
				"reporte": false, "reste_transforme": false,
				"nb_transformations": 0, "palier": 0,
			}
		var m = memoire.joueurs[player_index]
		# « partie » : la fiche du joueur dans RunData pour CETTE partie. Si
		# on recommence, le jeu en crée une neuve (voir _exit_tree).
		if not m.has("palier"):
			m.palier = 0
		# La fiche du joueur dit quel palier est déjà dans ses stats (14/12).
		# Elle est sauvegardée avec la partie, la mémoire non : après
		# « Continuer » (partie reprise en boutique) ou « Réessayer la
		# vague », c'est la fiche qui a raison.
		var en_fiche = ethtr_palier_en_fiche(player_index)
		if en_fiche > 0 and en_fiche <= effet.tiers.size() and en_fiche != m.palier:
			m.palier = en_fiche
			m.trigger = {}
			m.return_trigger = {}
		# Palier qu'on ne garde pas d'une vague à l'autre (ex. la Rage du
		# Berserker) : la nouvelle vague commence en forme humaine. Ses
		# effets de forme ont déjà été retirés en quittant la scène (_exit_tree).
		if m.palier > 0 and m.palier <= effet.tiers.size():
			var atteint = effet.tiers[m.palier - 1]
			if atteint != null and not atteint.keep_between_waves:
				m.palier = 0
				m.trigger = {}
				m.return_trigger = {}
		_ethtr_etats[player_index] = {"effet": effet, "memoire": m, "transforme": false,
			"partie": RunData.players_data[player_index], "palier_applique": 0,
			# Couleur du chrono avant toute transformation (remise au retour
			# à la forme humaine)
			"couleur_chrono": _wave_timer_label.modulate}
		var tous = [effet.trigger, effet.return_trigger]
		for t in effet.tiers:
			if t != null:
				tous.append(t.trigger)
				tous.append(t.return_trigger)
		for d in tous:
			if d != null and d.a_besoin_du_temps():
				_ethtr_temps_utile = true

		# Les coups reçus : certains déclencheurs y réagissent (événement "coup",
		# ex. une Concentration fragile qui perd un peu de jauge)
		var j = _ethtr_joueur(player_index)
		if j != null and not j.is_connected("took_damage", self, "_ethtr_coup"):
			j.connect("took_damage", self, "_ethtr_coup", [player_index])

		# Tous les indicateurs : « Indicator » puis la liste « Indicators »
		var liste_indicateurs = []
		if effet.indicator != null:
			liste_indicateurs.append(effet.indicator)
		for ind in effet.indicators:
			if ind != null:
				liste_indicateurs.append(ind)
		for ind in liste_indicateurs:
			var noeud = ind.creer_noeud()
			noeud.init(self, player_index, ind)
			if noeud.has_method("ajouter_a_la_scene"):
				noeud.ajouter_a_la_scene()
			else:
				# Un nœud fait maison sans cette fonction : dans le calque UI
				$UI.add_child_below_node(_hud, noeud)

		if effet.aura != null and j != null:
			effet.aura.creer(self, player_index, j)
		if effet.levitation != null and j != null:
			effet.levitation.creer(self, player_index, j)
		if effet.charge_sound != null and j != null:
			effet.charge_sound.creer(self, player_index, j)

		var ctx = _ethtr_contexte(player_index)
		if not effet.tiers.empty():
			# Paliers : on remet le palier atteint, puis on regarde si le
			# suivant est déjà prêt (jauge pleine, ou reporté)
			var ep = _ethtr_etats[player_index]
			var dp = _ethtr_declencheur_actif(ep)
			var pret = dp != null and dp.evenement("debut_vague", m[_ethtr_cle(ep)], ctx)
			# Un palier qu'on va quitter ne « monte » pas (son Return Trigger
			# sera écouté pendant la vague)
			if _ethtr_sortie_de_palier(ep):
				pret = false
			if m.palier > 0 or pret or m.reporte:
				paliers_debut.append(player_index)
			continue
		var go = false
		if effet.trigger != null:
			go = effet.trigger.evenement("debut_vague", m.trigger, ctx)
		if go or m.reporte or m.reste_transforme:
			au_debut.append(player_index)

	if not au_debut.empty():
		# false = ce minuteur s'arrête pendant la pause (comme le jeu)
		var minuteur = get_tree().create_timer(ETHTR_DELAI_DEBUT, false)
		minuteur.connect("timeout", self, "_ethtr_transformer_debut", [au_debut])
	if not paliers_debut.empty():
		var minuteur2 = get_tree().create_timer(ETHTR_DELAI_DEBUT, false)
		minuteur2.connect("timeout", self, "_ethtr_paliers_debut", [paliers_debut])


func _ethtr_transformer_debut(liste: Array) -> void:
	var avec_cinematique = []
	var sans_cinematique = []
	for player_index in liste:
		var m = _ethtr_etats[player_index].memoire
		# Resté transformé depuis la vague d'avant : pas de nouvelle cinématique
		if m.reste_transforme and not m.reporte:
			sans_cinematique.append(player_index)
		else:
			avec_cinematique.append(player_index)
	if not sans_cinematique.empty():
		_ethtr_transformer(sans_cinematique, false)
	if not avec_cinematique.empty():
		_ethtr_transformer(avec_cinematique, true)


# -----------------------------------------------------------------------------
#  Événements : « c'est le moment ? »
# -----------------------------------------------------------------------------

func _ethtr_evenement(nom: String) -> void:
	var a_transformer = []
	var a_quitter = []
	for player_index in _ethtr_etats:
		var e = _ethtr_etats[player_index]
		var ctx = _ethtr_contexte(player_index)
		if not e.effet.tiers.empty():
			var dp = _ethtr_declencheur_actif(e)
			if dp != null and dp.evenement(nom, e.memoire[_ethtr_cle(e)], ctx):
				if _ethtr_sortie_de_palier(e):
					a_quitter.append(player_index)
				else:
					a_transformer.append(player_index)
			continue
		if e.transforme:
			if e.effet.return_trigger != null and e.effet.return_trigger.evenement(nom, e.memoire.return_trigger, ctx):
				_ethtr_retour(player_index)
		else:
			if e.effet.trigger != null and e.effet.trigger.evenement(nom, e.memoire.trigger, ctx):
				a_transformer.append(player_index)
	if not a_quitter.empty():
		_ethtr_quitter_paliers(a_quitter)
	if not a_transformer.empty():
		_ethtr_demander(a_transformer)


# Un seul joueur, un événement « à lui » (coup reçu, ennemi tué…) : même
# logique que _ethtr_evenement, mais seulement pour ce joueur.
func _ethtr_evenement_joueur(player_index: int, nom: String, infos: Dictionary = {}) -> void:
	if not _ethtr_etats.has(player_index):
		return
	var e = _ethtr_etats[player_index]
	var d = _ethtr_declencheur_actif(e)
	if d == null:
		return
	var ctx = _ethtr_contexte(player_index)
	for cle in infos:
		ctx[cle] = infos[cle]
	if not d.evenement(nom, e.memoire[_ethtr_cle(e)], ctx):
		return
	if _ethtr_sortie_de_palier(e):
		_ethtr_quitter_paliers([player_index])
	elif e.transforme:
		_ethtr_retour(player_index)
	else:
		_ethtr_demander([player_index])


# Le joueur vient de prendre un coup (signal « took_damage » du jeu). Les
# coups esquivés ou à 0 dégât ne comptent pas.
func _ethtr_coup(_unit, value, _recul, _critique, esquive, _protege, _armure, _args, _type, _un_coup, player_index) -> void:
	if esquive or value <= 0:
		return
	_ethtr_evenement_joueur(player_index, "coup", {"degats": value})


# Un ennemi vient de mourir (fonction du jeu, branchée sur chaque ennemi).
# S'il a été tué par un joueur, ses déclencheurs reçoivent l'événement
# « kill » (ex. la jauge de rage du Berserker). infos : « elite » = true pour
# un boss ou une élite ; « valeur » = le poids de l'ennemi pour le jeu (le
# champ « value » de sa fiche de stats : 1 = petit, 3 = gros… ce qu'il lâche
# en matériaux).
func _on_enemy_died(enemy: Enemy, args: Entity.DieArgs) -> void:
	._on_enemy_died(enemy, args)
	if _cleaning_up or not args.enemy_killed_by_player:
		return
	var player_index = args.killed_by_player_index
	if player_index < 0:
		return
	var valeur = 1
	if enemy.stats != null and "value" in enemy.stats:
		valeur = int(enemy.stats.value)
	_ethtr_evenement_joueur(player_index, "kill", {"elite": enemy is Boss, "valeur": valeur})


# Règle de fin de vague : trop près de la fin -> reporté à la vague suivante
func _ethtr_demander(liste: Array) -> void:
	var maintenant = []
	for player_index in liste:
		var e = _ethtr_etats[player_index]
		if e.effet.end_of_wave_margin > 0.0 and _wave_timer.time_left <= e.effet.end_of_wave_margin:
			# Trop tard : reportée à la vague suivante, ou annulée si
			# « Postpone To Next Wave » est décochée
			if e.effet.postpone_to_next_wave:
				e.memoire.reporte = true
		else:
			maintenant.append(player_index)
	var normaux = []
	var paliers = []
	for player_index in maintenant:
		if _ethtr_etats[player_index].effet.tiers.empty():
			normaux.append(player_index)
		else:
			paliers.append(player_index)
	if not normaux.empty():
		_ethtr_transformer(normaux, true)
	if not paliers.empty():
		_ethtr_monter(paliers, true)


# -----------------------------------------------------------------------------
#  Paliers (transformation qui monte niveau par niveau)
# -----------------------------------------------------------------------------

# Début de vague : on remet le palier atteint (sans cinématique), puis on
# monte d'un palier ceux dont le suivant est déjà prêt
func _ethtr_paliers_debut(liste: Array) -> void:
	var a_monter = []
	for player_index in liste:
		var e = _ethtr_etats[player_index]
		var joueur = _ethtr_joueur(player_index)
		if joueur == null:
			continue
		var p = e.memoire.palier
		if p > 0 and e.palier_applique == 0:
			if ethtr_palier_en_fiche(player_index) == p:
				# Ses stats sont restées pendant la boutique (14/12) : on ne
				# remet que les effets de forme qui n'y restent pas
				e.effet.tiers[p - 1].formes_appliquer(player_index, joueur, true)
			else:
				# Ancienne partie (avant le 14/12) : on remet tout, comme avant
				e.effet.tiers[p - 1].formes_appliquer(player_index, joueur)
				ethtr_noter_palier_en_fiche(player_index, p)
			e.palier_applique = p
			e.effet.changement_de_palier(0, p).changer_visage(joueur._item_appearances, true)
			_ethtr_recalculer_pv(player_index)
			joueur.set_meta(ETHTR_POST_IT, e.effet.transformation_name)
			var c = e.effet.tiers[p - 1].color
			if c.a > 0.0:
				_wave_timer_label.change_color(c)
		# Un palier qu'on quitte (Return Trigger) ne « monte » pas
		if _ethtr_sortie_de_palier(e):
			continue
		var dp = _ethtr_declencheur_actif(e)
		if e.memoire.reporte or (dp != null and dp.progression(e.memoire.trigger, _ethtr_contexte(player_index)) >= 1.0):
			a_monter.append(player_index)
	if not a_monter.empty():
		_ethtr_monter(a_monter, true)


# Monter d'un palier (le Trigger du palier suivant s'est déclenché)
func _ethtr_monter(liste: Array, avec_cinematique: bool) -> void:
	var cibles = []
	for player_index in liste:
		cibles.append(_ethtr_etats[player_index].memoire.palier + 1)
	_ethtr_aller_aux_paliers(liste, cibles, avec_cinematique)


# Quitter le palier actuel (son Return Trigger s'est déclenché) : on va là
# où dit son « Then Tier » (0 = forme humaine)
func _ethtr_quitter_paliers(liste: Array) -> void:
	var cibles = []
	for player_index in liste:
		var e = _ethtr_etats[player_index]
		cibles.append(e.effet.tiers[e.memoire.palier - 1].then_tier)
	_ethtr_aller_aux_paliers(liste, cibles, true)


# Le cœur des paliers : chaque joueur de « liste » passe au palier de même
# rang dans « cibles » (0 = forme humaine). Retire les effets de forme du
# palier quitté, applique ceux du nouveau, change le visage, joue la
# cinématique du nouveau palier (aucune pour le retour à la forme humaine).
func _ethtr_aller_aux_paliers(liste: Array, cibles: Array, avec_cinematique: bool) -> void:
	var joueurs = []
	var visages = []
	var indexes = []
	var paliers = []
	var couleurs_avant = []
	for i in liste.size():
		var player_index = liste[i]
		var cible = cibles[i]
		var joueur = _ethtr_joueur(player_index)
		if joueur == null:
			continue
		var e = _ethtr_etats[player_index]
		var p = e.memoire.palier
		if cible == p or cible < 0 or cible > e.effet.tiers.size():
			continue
		if cible > 0 and e.effet.tiers[cible - 1] == null:
			continue
		# Couleur AVANT de changer (palier actuel ; au palier 0 : la « Base
		# Color » de l'aura s'il y en a une, sinon blanc)
		var base = e.effet.aura.base_color if e.effet.aura != null else Color(1, 1, 1, 1)
		var couleur_avant = ethtr_couleur_actuelle(player_index, base)
		# Cas rare : palier resté dans la fiche mais pas encore remis cette
		# vague (patate absente au début de la vague) : on complète d'abord,
		# pour que le retrait juste après enlève tout, sans rien oublier
		if e.palier_applique == 0 and p > 0 and ethtr_palier_en_fiche(player_index) == p:
			e.effet.tiers[p - 1].formes_appliquer(player_index, joueur, true)
			e.palier_applique = p
		if e.palier_applique > 0:
			e.effet.tiers[e.palier_applique - 1].formes_retirer(player_index, joueur)
		if cible > 0:
			e.effet.tiers[cible - 1].formes_appliquer(player_index, joueur)
		e.palier_applique = cible
		e.memoire.palier = cible
		ethtr_noter_palier_en_fiche(player_index, cible)
		e.memoire.reporte = false
		# Les jauges repartent de zéro (celle du palier suivant, et celle du
		# « Return Trigger » du nouveau palier)
		e.memoire.trigger = {}
		e.memoire.return_trigger = {}
		_ethtr_recalculer_pv(player_index)
		var visage = e.effet.changement_de_palier(p, cible)

		if cible == 0:
			# Retour à la forme humaine : tout de suite, sans cinématique
			visage.changer_visage(joueur._item_appearances, false)
			if joueur.has_meta(ETHTR_POST_IT):
				joueur.remove_meta(ETHTR_POST_IT)
			_wave_timer_label.change_color(e.couleur_chrono)
			emit_signal("ethtr_transformation_finie", player_index, e.effet.transformation_name)
			continue

		e.memoire.nb_transformations += 1
		joueur.set_meta(ETHTR_POST_IT, e.effet.transformation_name)
		couleurs_avant.append(couleur_avant)
		joueurs.append(joueur)
		visages.append(visage)
		indexes.append(player_index)
		paliers.append(e.effet.tiers[cible - 1])

	if joueurs.empty():
		return
	var premier = paliers[0]
	if premier.color.a > 0.0:
		_wave_timer_label.change_color(premier.color)
	_wave_timer_label.text = str(ceil(_wave_timer.time_left))

	var recette = premier.cinematic if premier.cinematic != null else _ethtr_etats[indexes[0]].effet.cinematic
	if avec_cinematique and recette != null:
		var lecteur = ETHTR_LECTEUR.new()
		lecteur.init(joueurs, visages, recette, _ethtr_version_longue(recette, indexes))
		# Les couches peuvent prendre la couleur d'avant ou d'après la montée
		lecteur.couleur_avant = couleurs_avant[0]
		lecteur.couleur_apres = premier.color if premier.color.a > 0.0 else Color(1, 1, 1, 1)
		add_child(lecteur)
	else:
		for i in joueurs.size():
			visages[i].changer_visage(joueurs[i]._item_appearances, true)

	for i in indexes.size():
		emit_signal("ethtr_transformation_commencee", indexes[i], _ethtr_etats[indexes[i]].effet.transformation_name)


# -----------------------------------------------------------------------------
#  Se transformer / redevenir normal
# -----------------------------------------------------------------------------

func _ethtr_transformer(liste: Array, avec_cinematique: bool) -> void:
	var joueurs = []
	var effets = []
	var indexes = []
	for player_index in liste:
		var joueur = _ethtr_joueur(player_index)
		if joueur == null:
			continue
		var e = _ethtr_etats[player_index]
		if e.transforme:
			continue
		e.transforme = true
		e.memoire.reporte = false
		e.memoire.reste_transforme = false
		e.memoire.nb_transformations += 1
		e.effet.transformer(player_index)
		e.effet.formes_appliquer(player_index, joueur)
		_ethtr_recalculer_pv(player_index)
		joueur.set_meta(ETHTR_POST_IT, e.effet.transformation_name)
		if e.effet.trigger != null:
			e.effet.trigger.evenement("transformation", e.memoire.trigger, _ethtr_contexte(player_index))
		joueurs.append(joueur)
		effets.append(e.effet)
		indexes.append(player_index)

	if joueurs.empty():
		return

	# Chrono : la couleur du 1er effet (on passe APRÈS le jeu, elle l'emporte).
	var premier = effets[0]
	if premier.theme_color.a > 0.0:
		_wave_timer_label.change_color(premier.theme_color)
	# Le chrono ne réécrit son chiffre qu'une fois par image : si la
	# cinématique met le jeu en pause tout de suite, il resterait figé sur le
	# chiffre précédent. On le met à jour nous-mêmes (même calcul que le jeu).
	_wave_timer_label.text = str(ceil(_wave_timer.time_left))

	var recette = premier.cinematic
	if avec_cinematique and recette != null:
		var lecteur = ETHTR_LECTEUR.new()
		lecteur.init(joueurs, effets, recette, _ethtr_version_longue(recette, indexes))
		add_child(lecteur)
	else:
		for i in joueurs.size():
			effets[i].changer_visage(joueurs[i]._item_appearances, true)

	# Signaux APRÈS tout le reste : ceux qui écoutent voient une patate déjà transformée
	for i in indexes.size():
		emit_signal("ethtr_transformation_commencee", indexes[i], effets[i].transformation_name)


func _ethtr_retour(player_index: int) -> void:
	var e = _ethtr_etats[player_index]
	if not e.transforme:
		return
	e.transforme = false
	e.effet.formes_retirer(player_index, _ethtr_joueur_brut(player_index))
	e.effet.detransformer(player_index)
	_ethtr_recalculer_pv(player_index)
	var joueur = _ethtr_joueur(player_index)
	if joueur != null:
		e.effet.changer_visage(joueur._item_appearances, false)
		if joueur.has_meta(ETHTR_POST_IT):
			joueur.remove_meta(ETHTR_POST_IT)
	if e.effet.trigger != null:
		e.effet.trigger.evenement("return_trigger", e.memoire.trigger, _ethtr_contexte(player_index))
	emit_signal("ethtr_transformation_finie", player_index, e.effet.transformation_name)


# Version longue ou courte, selon le réglage de la recette
func _ethtr_version_longue(recette, indexes: Array) -> bool:
	match recette.long_version:
		0:  # 1re transformation de la partie
			for player_index in indexes:
				if _ethtr_etats[player_index].memoire.nb_transformations == 1:
					return true
			return false
		1:  # 1re vague
			return RunData.current_wave == 1
		2:  # Toujours
			return true
	return false  # Jamais


# -----------------------------------------------------------------------------
#  Outils
# -----------------------------------------------------------------------------

# L'effet Transformation du personnage de ce joueur (ou null). Publique
# (sans « _ ») : les autres mods peuvent s'en servir.
func ethtr_effet(player_index: int):
	var perso = RunData.get_player_character(player_index)
	if perso == null:
		return null
	for effet in perso.effects:
		if effet is ETHTR_EFFET:
			return effet
	return null


# Ce joueur est-il transformé en ce moment ? (publique aussi)
func ethtr_est_transforme(player_index: int) -> bool:
	if not _ethtr_etats.has(player_index):
		return false
	var e = _ethtr_etats[player_index]
	return e.transforme or e.palier_applique > 0


# Le perso est-il sur un palier qu'il va QUITTER (palier avec « Return
# Trigger », ex. Rage ou Fatigue du Berserker) ? Publique : l'indicateur
# montre alors une jauge qui se vide.
func ethtr_palier_a_quitter(player_index: int) -> bool:
	return _ethtr_etats.has(player_index) and _ethtr_sortie_de_palier(_ethtr_etats[player_index])


# Ce perso a-t-il une transformation à paliers ? (publique)
func ethtr_a_paliers(player_index: int) -> bool:
	return _ethtr_etats.has(player_index) and not _ethtr_etats[player_index].effet.tiers.empty()


# Palier atteint (0 = forme normale). Publique.
func ethtr_palier(player_index: int) -> int:
	return _ethtr_etats[player_index].memoire.palier if _ethtr_etats.has(player_index) else 0


# Couleur de la jauge : celle du palier VERS lequel on va (le dernier une fois
# tout atteint) ; sans paliers, la couleur du thème. Publique.
func ethtr_couleur_jauge(player_index: int) -> Color:
	if not _ethtr_etats.has(player_index):
		return Color(1, 1, 1, 0)
	var e = _ethtr_etats[player_index]
	var t = e.effet.tiers
	if t.empty():
		return e.effet.theme_color
	# Sur un palier qu'on va quitter : la couleur de CE palier (la jauge
	# montre le temps qu'il reste dedans)
	if _ethtr_sortie_de_palier(e):
		var actuel = t[e.memoire.palier - 1]
		return actuel.color
	var p = int(min(e.memoire.palier, t.size() - 1))
	return t[p].color if t[p] != null else Color(1, 1, 1, 0)


# Nombre de paliers de ce perso (0 = transformation simple). Publique.
func ethtr_nombre_paliers(player_index: int) -> int:
	return _ethtr_etats[player_index].effet.tiers.size() if _ethtr_etats.has(player_index) else 0


# L'image n° « rang » du visage du palier VISÉ (le dernier une fois tout
# atteint) : pour montrer « où on va » dans un indicateur. Publique.
func ethtr_visage_vise(player_index: int, rang: int = 0) -> Texture:
	if not _ethtr_etats.has(player_index):
		return null
	var e = _ethtr_etats[player_index]
	var n = e.effet.tiers.size()
	# Sur un palier qu'on va quitter : son propre visage
	var vise = e.memoire.palier if _ethtr_sortie_de_palier(e) else int(min(e.memoire.palier + 1, n))
	var images = e.effet.visage_du_palier(vise)
	return images[rang] if rang < images.size() else null


# Le déclencheur en cours signale-t-il une gêne ? (ex. Concentration près
# d'un mur). Publique : un indicateur peut le montrer.
func ethtr_alerte(player_index: int) -> bool:
	if not _ethtr_etats.has(player_index):
		return false
	# Vague finie (ou pas commencée) : plus d'alerte, donc plus de bip
	if _wave_timer.is_stopped() or _wave_timer.time_left <= 0.0:
		return false
	var e = _ethtr_etats[player_index]
	var d = _ethtr_declencheur_actif(e)
	if d == null or not d.has_method("alerte"):
		return false
	return d.alerte(e.memoire[_ethtr_cle(e)], _ethtr_contexte(player_index))


# Couleur du palier ATTEINT (pas celui visé) : « base » avant le 1er palier
# ou sans paliers. Pour une aura aux couleurs des cheveux actuels. Publique.
func ethtr_couleur_actuelle(player_index: int, base: Color = Color(1, 1, 1, 1)) -> Color:
	if not _ethtr_etats.has(player_index):
		return base
	var e = _ethtr_etats[player_index]
	var p = e.memoire.palier
	var t = e.effet.tiers
	if p > 0 and p <= t.size() and t[p - 1] != null and t[p - 1].color.a > 0.0:
		return t[p - 1].color
	return base


# La ressource du palier ATTEINT (null au palier 0 ou sans paliers).
# Publique : l'aura y lit sa couleur et sa taille.
# Le palier dont les effets de forme sont déjà dans les stats du joueur
# (0 = aucun). Noté parmi ses effets (RunData.get_player_effects) : le jeu
# sauvegarde ces effets avec la partie, et les remet tels quels en
# « Réessayer la vague ». Ainsi les stats et ce numéro restent toujours
# d'accord. int() : après un chargement, les nombres reviennent en décimal.
func ethtr_palier_en_fiche(player_index: int) -> int:
	if player_index < 0 or player_index >= RunData.players_data.size():
		return 0
	var effects = RunData.get_player_effects(player_index)
	return int(effects.get(Keys.generate_hash(ETHTR_CLE_PALIER_FICHE), 0))


func ethtr_noter_palier_en_fiche(player_index: int, palier: int) -> void:
	if player_index < 0 or player_index >= RunData.players_data.size():
		return
	var effects = RunData.get_player_effects(player_index)
	var cle = Keys.generate_hash(ETHTR_CLE_PALIER_FICHE)
	if palier > 0:
		effects[cle] = palier
	else:
		effects.erase(cle)


func ethtr_palier_atteint(player_index: int):
	if not _ethtr_etats.has(player_index):
		return null
	var e = _ethtr_etats[player_index]
	var p = e.memoire.palier
	if p > 0 and p <= e.effet.tiers.size():
		return e.effet.tiers[p - 1]
	return null


# Le déclencheur en cours est-il en train de se remplir ? (Concentration :
# immobile et jauge pas pleine). Publique : sert à l'aura.
func ethtr_en_charge(player_index: int) -> bool:
	if not _ethtr_etats.has(player_index):
		return false
	var e = _ethtr_etats[player_index]
	var d = _ethtr_declencheur_actif(e)
	if d == null or not d.has_method("en_charge"):
		return false
	return d.en_charge(e.memoire[_ethtr_cle(e)], _ethtr_contexte(player_index))


# Signale un déplacement que le joueur n'a pas fait au clavier (téléportation,
# projection…) : le déclencheur en cours reçoit l'événement « mouvement ».
# Une Concentration le compte comme si le joueur avait bougé. Publique : les
# mods de personnages l'appellent (ex. Téléportation éclair du Super Guerrier).
func ethtr_signaler_mouvement(player_index: int) -> void:
	if not _ethtr_etats.has(player_index):
		return
	var e = _ethtr_etats[player_index]
	var d = _ethtr_declencheur_actif(e)
	if d != null:
		d.evenement("mouvement", e.memoire[_ethtr_cle(e)], _ethtr_contexte(player_index))


# Un arbre vient d'être abattu par ce joueur : le déclencheur en cours reçoit
# l'événement « arbre » (ex. la lune du Loup-garou, « Seconds Per Tree »).
# Publique : appelée par extensions/neutral.gd.
func ethtr_signaler_arbre(player_index: int) -> void:
	# Patate transformée : le « Trigger » peut compter l'arbre en coulisse
	# (ex. « Trees While Transformed » de la jauge de temps)
	if _ethtr_etats.has(player_index):
		var e = _ethtr_etats[player_index]
		if e.transforme and e.effet.tiers.empty() and e.effet.trigger != null and e.effet.trigger.has_method("evenement_pendant_forme"):
			e.effet.trigger.evenement_pendant_forme("arbre", e.memoire.trigger, _ethtr_contexte(player_index))
	_ethtr_evenement_joueur(player_index, "arbre")


# Nombre de transformations de ce joueur depuis le début de la partie (la
# transformation en cours comprise). Publique : ex. « Bonus Per
# Transformation » de l'effet de forme Stats.
func ethtr_nb_transformations(player_index: int) -> int:
	if _ethtr_etats.has(player_index):
		return int(_ethtr_etats[player_index].memoire.nb_transformations)
	return 0


# Progression à afficher, de 0 à 1 (-1 = rien à afficher) : celle du
# « Trigger » avant la forme, celle du « Return Trigger » pendant. Publique : un
# indicateur fait maison peut s'en servir.
func ethtr_progression(player_index: int) -> float:
	if not _ethtr_etats.has(player_index):
		return -1.0
	var e = _ethtr_etats[player_index]
	var d = _ethtr_declencheur_actif(e)
	if not e.effet.tiers.empty() and d == null and e.memoire.palier >= e.effet.tiers.size():
		return 1.0  # tous les paliers atteints : jauge pleine
	if d == null:
		return -1.0
	return d.progression(e.memoire[_ethtr_cle(e)], _ethtr_contexte(player_index))


# Le déclencheur qu'on écoute en ce moment :
#   - paliers : le « Return Trigger » du palier actuel s'il en a un (on va le
#     quitter), sinon le « Trigger » du palier suivant (on va monter) ;
#   - sans paliers : « Return Trigger » pendant la forme et « Trigger » avant.
func _ethtr_declencheur_actif(e):
	var t = e.effet.tiers
	if not t.empty():
		if _ethtr_sortie_de_palier(e):
			return t[e.memoire.palier - 1].return_trigger
		var p = e.memoire.palier
		return t[p].trigger if p < t.size() and t[p] != null else null
	return e.effet.return_trigger if e.transforme else e.effet.trigger


# true si le perso est sur un palier qui a un « Return Trigger » : ce qu'on
# écoute alors, c'est le moment de QUITTER ce palier
func _ethtr_sortie_de_palier(e) -> bool:
	var t = e.effet.tiers
	var p = e.memoire.palier
	return p > 0 and p <= t.size() and t[p - 1] != null and t[p - 1].return_trigger != null


# Dans quelle case de la mémoire le déclencheur actif garde son état
func _ethtr_cle(e) -> String:
	if not e.effet.tiers.empty():
		return "return_trigger" if _ethtr_sortie_de_palier(e) else "trigger"
	return "return_trigger" if e.transforme else "trigger"


func _ethtr_joueur(player_index: int):
	if player_index >= _players.size() or not is_instance_valid(_players[player_index]):
		return null
	var joueur = _players[player_index]
	if joueur.dead or joueur.is_queued_for_deletion() or not joueur.is_inside_tree():
		return null
	return joueur


# Le nœud de la patate même si elle est morte ou en train de quitter la
# scène (pour tout remettre en ordre en partant). null s'il n'existe plus.
func _ethtr_joueur_brut(player_index: int):
	if player_index < _players.size() and is_instance_valid(_players[player_index]):
		return _players[player_index]
	return null


func _ethtr_contexte(player_index: int) -> Dictionary:
	return {
		"main": self,
		"player_index": player_index,
		"joueur": _ethtr_joueur(player_index),
		"vague": RunData.current_wave,
		"temps_restant": _wave_timer.time_left,
		"duree_vague": _wave_timer.wait_time,
		"transforme": ethtr_est_transforme(player_index),
	}


# La mémoire de la partie, accrochée à RunData. On la remet à zéro quand une
# nouvelle partie commence (vague 1) ou si on revient en arrière.
func _ethtr_memoire() -> Dictionary:
	var vague = RunData.current_wave
	if RunData.has_meta(ETHTR_MEMOIRE):
		var memoire = RunData.get_meta(ETHTR_MEMOIRE)
		if vague > 1 and vague >= memoire.vague:
			memoire.vague = vague
			return memoire
	var neuve = {"vague": vague, "joueurs": {}}
	RunData.set_meta(ETHTR_MEMOIRE, neuve)
	return neuve


# Recalcule les stats de la patate tout de suite (l'image suivante n'arrive
# pas pendant une cinématique en pause), puis empêche les PV actuels de
# dépasser les PV max : le jeu ne le fait pas quand les PV max BAISSENT.
# Quand ils MONTENT, update_player_stats rajoute lui-même la différence.
func _ethtr_recalculer_pv(player_index: int) -> void:
	var joueur = _ethtr_joueur(player_index)
	if joueur == null:
		return
	joueur.update_player_stats()
	if joueur.current_stats.health > joueur.max_stats.health:
		joueur.current_stats.health = joueur.max_stats.health
	joueur.emit_signal("health_updated", joueur, joueur.current_stats.health, joueur.max_stats.health)
