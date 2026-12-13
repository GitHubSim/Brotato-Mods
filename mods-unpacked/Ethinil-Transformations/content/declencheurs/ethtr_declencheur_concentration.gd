extends "res://mods-unpacked/Ethinil-Transformations/content/declencheurs/ethtr_declencheur.gd"

# =============================================================================
#  Déclencheur « Concentration » : la jauge se remplit quand le joueur reste
#  IMMOBILE (il se concentre). Pleine = c'est le moment.
#
#  « While Moving » : ce que fait la jauge quand il bouge :
#    Pause : elle attend (on garde ce qui est rempli) ;
#    Drain : elle redescend de « Drain Speed » secondes par seconde ;
#    Reset : elle retombe à zéro.
#
#  « Hit Penalty » : chaque coup reçu (non esquivé) fait perdre cette part
#  de la jauge (Concentration fragile).
#
#  « Edge Distance » / « Edge Multiplier » : à moins de « Edge Distance »
#  pixels d'un bord de l'arène, la jauge monte moins vite (0,5 = 2x moins
#  vite). 0 = désactivé. L'indicateur le signale (alerte()).
#
#  Immobile = le joueur ne demande aucun déplacement (la même information que
#  le jeu utilise pour ses bonus « quand vous ne bougez pas »).
#
#  Événement « mouvement » (envoyé par ethtr_signaler_mouvement du moteur) :
#  un déplacement que le joueur n'a pas demandé au clavier (ex. la
#  Téléportation éclair du Super Guerrier) compte comme un mouvement pendant
#  « MOUVEMENT_FORCE » secondes : la jauge fait ce que dit « While Moving »
#  et en_charge() repasse à false (les matériaux en lévitation retombent).
# =============================================================================

export(float) var seconds = 20.0
export(int, "Pause", "Drain", "Reset") var while_moving = 0
export(float) var drain_speed = 1.0
# true = ce qui est rempli reste d'une vague à l'autre
export(bool) var keep_between_waves = true
# Concentration fragile : part de la jauge perdue à chaque coup reçu
# (0,05 = 5 % de la jauge complète ; 0 = les coups ne font rien)
export(float, 0.0, 1.0) var hit_penalty = 0.0
# Secondes de jauge perdues à chaque coup reçu (s'ajoute à « Hit Penalty ») :
# le même coût à tous les paliers, quelle que soit leur durée
export(float) var hit_penalty_seconds = 0.0
# Près des bords : distance (pixels du monde ; l'arène de base fait environ
# 2 000 px de côté) et vitesse de remplissage (0,5 = moitié). 0 = désactivé.
export(float) var edge_distance = 0.0
export(float, 0.0, 1.0) var edge_multiplier = 0.5

# Durée (secondes) pendant laquelle un « mouvement » signalé compte comme si
# le joueur bougeait : assez pour que tout ce qui regarde en_charge() le voie
const MOUVEMENT_FORCE = 0.15


func _preparer(etat: Dictionary) -> void:
	if not etat.has("secondes"):
		etat.secondes = 0.0


func evenement(nom: String, etat: Dictionary, _contexte: Dictionary) -> bool:
	_preparer(etat)
	if nom == "debut_vague":
		if not keep_between_waves:
			etat.secondes = 0.0
		return etat.secondes >= seconds
	if nom == "transformation" or nom == "return_trigger":
		etat.secondes = 0.0
	if nom == "mouvement":
		etat.mouvement_force = MOUVEMENT_FORCE
		etat.en_charge = false
	if nom == "coup" and (hit_penalty > 0.0 or hit_penalty_seconds > 0.0):
		etat.secondes = max(0.0, etat.secondes - hit_penalty * seconds - hit_penalty_seconds)
	return false


func a_besoin_du_temps() -> bool:
	return true


func temps(delta: float, etat: Dictionary, contexte: Dictionary) -> bool:
	_preparer(etat)
	var joueur = contexte.joueur
	if joueur == null:
		return false
	var immobile = true
	if "_current_movement" in joueur:
		immobile = joueur._current_movement == Vector2.ZERO
	# Un mouvement signalé (téléportation…) : on fait comme s'il bougeait
	if etat.get("mouvement_force", 0.0) > 0.0:
		etat.mouvement_force -= delta
		immobile = false
	etat.pres_du_bord = _pres_du_bord(joueur)
	etat.en_charge = immobile and etat.secondes < seconds
	if immobile:
		var vitesse = edge_multiplier if etat.pres_du_bord else 1.0
		etat.secondes = min(etat.secondes + delta * vitesse, seconds)
	elif while_moving == 1:
		etat.secondes = max(0.0, etat.secondes - delta * drain_speed)
	elif while_moving == 2:
		etat.secondes = 0.0
	return etat.secondes >= seconds


func progression(etat: Dictionary, _contexte: Dictionary) -> float:
	_preparer(etat)
	return etat.secondes / max(seconds, 0.01)


# Le joueur est-il à moins de « Edge Distance » d'un bord de l'arène ?
# ZoneService (un singleton du jeu) connaît les coins de l'arène.
func _pres_du_bord(joueur) -> bool:
	if edge_distance <= 0.0:
		return false
	var p: Vector2 = joueur.global_position
	var mini: Vector2 = ZoneService.current_zone_min_position
	var maxi: Vector2 = ZoneService.current_zone_max_position
	if maxi == Vector2.ZERO:
		return false
	var distance = min(min(p.x - mini.x, maxi.x - p.x), min(p.y - mini.y, maxi.y - p.y))
	return distance < edge_distance


func alerte(etat: Dictionary, _contexte: Dictionary) -> bool:
	return etat.get("pres_du_bord", false)


func en_charge(etat: Dictionary, _contexte: Dictionary) -> bool:
	return etat.get("en_charge", false)
