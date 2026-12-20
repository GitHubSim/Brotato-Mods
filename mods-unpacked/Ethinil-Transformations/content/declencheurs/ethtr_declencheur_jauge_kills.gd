extends "res://mods-unpacked/Ethinil-Transformations/content/declencheurs/ethtr_declencheur.gd"

# =============================================================================
#  Déclencheur « Jauge de kills » : une jauge que les ennemis TUÉS par le
#  joueur remplissent (événement « kill », envoyé par le moteur).
#
#  Deux modes :
#    Fill  : la jauge part de 0, chaque kill la remplit ; pleine = c'est le
#            moment. Sans kill pendant « Decay Delay » secondes, elle
#            redescend de « Decay Per Second » (le perso « se calme »).
#            -> case « Trigger » (ex. la Rage du Berserker).
#    Drain : la jauge part PLEINE et se vide toute seule en « Drain Seconds »
#            secondes ; chaque kill la recharge de « Refill Per Kill » ;
#            vide = c'est le moment. « Max Refill » plafonne ce qu'on peut
#            regagner pendant une même rage (sinon : rage infinie si on tue
#            assez vite).
#            -> case « Return Trigger » (la rage dure tant qu'on tue).
#
#  La jauge est une part de 0 à 1 (0,5 = à moitié pleine), gardée dans
#  « etat » (un dictionnaire par joueur, voir la base).
# =============================================================================

enum Mode { FILL, DRAIN }

export(Mode) var mode = Mode.FILL

# --- Mode Fill ---------------------------------------------------------------
# Nombre de kills pour remplir la jauge
export(int, 1, 10000) var kills_to_fill = 50
# Une élite ou un boss compte pour autant de kills
export(int, 1, 1000) var elite_kill_value = 10
# Coché : un ennemi normal compte pour son poids dans le jeu (le champ
# « value » de sa fiche de stats, aussi ce qu'il lâche en matériaux) :
# 1 pour un petit, 3 pour un gros comme le Bruiser. Décoché : 1 chacun.
export(bool) var use_enemy_value = false
# Avec « Use Enemy Value » : jamais plus que ça. Les voleurs de butin
# valent 8 (pour leur butin, pas leur taille) : 3 les ramène à « gros ».
export(int, 1, 100) var max_enemy_value = 3
# Secondes sans kill avant que la jauge redescende (0 = tout de suite)
export(float) var decay_delay = 2.0
# Part de la jauge perdue par seconde une fois « Decay Delay » passé
# (0,05 = 5 % par seconde ; 0 = la jauge ne redescend jamais)
export(float, 0.0, 1.0) var decay_per_second = 0.05
# true = ce qui est rempli reste d'une vague à l'autre
export(bool) var keep_between_waves = false
# Facultatif : « Kills To Fill » qui dépend d'une stat du joueur (une
# ressource « Valeur selon une stat », ethtr_duree_selon_stat.gd).
# Vide = « Kills To Fill ».
export(Resource) var kills_to_fill_by_stat = null
# Facultatif : la baisse comptée en KILLS perdus par seconde (1,5 = la
# jauge perd l'équivalent d'un kill et demi par seconde), au lieu d'une
# part de la jauge. Utile quand la taille de la jauge change : une grande
# jauge ne se vide pas plus vite qu'une petite. 0 = « Decay Per Second ».
export(float) var decay_kills_per_second = 0.0

# --- Mode Drain --------------------------------------------------------------
# Secondes pour que la jauge pleine se vide sans aucun kill
export(float) var drain_seconds = 8.0
# Part de la jauge rendue par kill (0,05 = 5 %) ; une élite compte
# « Elite Kill Value » fois
export(float, 0.0, 1.0) var refill_per_kill = 0.05
# Plafond : part de la jauge qu'on peut regagner EN TOUT pendant une même
# rage (0,5 = au plus une demi-jauge en plus, soit « Drain Seconds » x 1,5
# au maximum). 0 = pas de plafond (la rage peut durer tant qu'on tue).
export(float, 0.0, 10.0) var max_refill = 0.0
# Facultatif : « Drain Seconds » qui dépend d'une stat du joueur (une
# ressource « Valeur selon une stat », ethtr_duree_selon_stat.gd). Calculée
# au début de chaque rage. Vide = « Drain Seconds ».
export(Resource) var drain_seconds_by_stat = null
# Facultatif : la recharge comptée en SECONDES de forme gagnées par kill
# (0,1 = chaque kill rajoute 0,1 s), au lieu d'une part de la jauge.
# « Max Refill » reste une part de la jauge. 0 = « Refill Per Kill ».
export(float) var refill_seconds_per_kill = 0.0


func _preparer(etat: Dictionary) -> void:
	if not etat.has("valeur"):
		etat.valeur = 1.0 if mode == Mode.DRAIN else 0.0
		etat.depuis_kill = 999.0
		etat.rendu = 0.0   # part déjà regagnée par les kills (mode Drain)


func evenement(nom: String, etat: Dictionary, contexte: Dictionary) -> bool:
	_preparer(etat)
	match nom:
		"kill":
			var nb = 1
			if contexte.get("elite", false):
				nb = elite_kill_value
			elif use_enemy_value:
				nb = int(clamp(contexte.get("valeur", 1), 1, max_enemy_value))
			etat.depuis_kill = 0.0
			if mode == Mode.FILL:
				etat.valeur = min(1.0, etat.valeur + float(nb) / _kills(contexte))
				return etat.valeur >= 1.0
			var gain = refill_per_kill * nb
			if refill_seconds_per_kill > 0.0:
				gain = refill_seconds_per_kill * nb / _drain(etat, contexte)
			if max_refill > 0.0:
				gain = min(gain, max(0.0, max_refill - etat.get("rendu", 0.0)))
			# On ne compte que ce qui est vraiment ajouté (la jauge ne dépasse pas 1)
			gain = min(gain, 1.0 - etat.valeur)
			etat.rendu = etat.get("rendu", 0.0) + gain
			etat.valeur += gain
		"debut_vague":
			if mode == Mode.FILL and not keep_between_waves:
				etat.valeur = 0.0
			if mode == Mode.FILL:
				return etat.valeur >= 1.0
		"transformation", "return_trigger":
			etat.erase("valeur")
			etat.erase("drain")
			_preparer(etat)
	return false


func a_besoin_du_temps() -> bool:
	return true


func temps(delta: float, etat: Dictionary, contexte: Dictionary) -> bool:
	_preparer(etat)
	etat.depuis_kill += delta
	if mode == Mode.DRAIN:
		etat.valeur = max(0.0, etat.valeur - delta / _drain(etat, contexte))
		return etat.valeur <= 0.0
	if etat.depuis_kill >= decay_delay:
		var baisse = decay_per_second
		if decay_kills_per_second > 0.0:
			baisse = decay_kills_per_second / _kills(contexte)
		if baisse > 0.0:
			etat.valeur = max(0.0, etat.valeur - delta * baisse)
	return etat.valeur >= 1.0


# Kills pour remplir la jauge (mode Fill) : fixe, ou selon une stat.
# Relu à chaque fois (la stat ne bouge qu'en boutique, entre les vagues).
func _kills(contexte: Dictionary) -> float:
	if kills_to_fill_by_stat != null:
		return max(1.0, round(kills_to_fill_by_stat.valeur(contexte.get("player_index", 0))))
	return float(max(1, kills_to_fill))


# Durée de CETTE forme (mode Drain) : calculée une fois, à son début, puis
# gardée dans « etat » (effacée à la transformation et au retour)
func _drain(etat: Dictionary, contexte: Dictionary) -> float:
	if not etat.has("drain"):
		etat.drain = drain_seconds
		if drain_seconds_by_stat != null:
			etat.drain = drain_seconds_by_stat.valeur(contexte.get("player_index", 0))
	return max(0.01, etat.drain)


# 0 = loin, 1 = c'est le moment (convention de la base) : en Drain, le moment
# c'est la jauge vide, donc on renvoie la part déjà vidée
func progression(etat: Dictionary, _contexte: Dictionary) -> float:
	_preparer(etat)
	return etat.valeur if mode == Mode.FILL else 1.0 - etat.valeur


# Pour l'aura : la jauge monte (un kill il y a peu, et pas encore pleine)
func en_charge(etat: Dictionary, _contexte: Dictionary) -> bool:
	return mode == Mode.FILL and etat.get("depuis_kill", 999.0) < decay_delay and etat.get("valeur", 0.0) < 1.0


# Pour l'indicateur : la jauge redescend (le perso se calme)
func alerte(etat: Dictionary, _contexte: Dictionary) -> bool:
	return mode == Mode.FILL and etat.get("depuis_kill", 0.0) >= decay_delay and etat.get("valeur", 0.0) > 0.0
