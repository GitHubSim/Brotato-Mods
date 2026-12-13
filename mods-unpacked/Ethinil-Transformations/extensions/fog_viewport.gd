extends "res://visual_effects/fog_viewport.gd"

# =============================================================================
#  Extension du brouillard de guerre du jeu (les vagues « brouillard »).
#
#  Dans le jeu : en début de vague, _initialize() SUPPRIME le brouillard si
#  ce n'est pas une vague de brouillard. Deux cas pour nous :
#
#  1. BROUILLARD DE FORME (effet de forme Brouillard,
#     content/formes/ethtr_forme_brouillard.gd) : on le garde caché ; on
#     l'allume quand la patate se transforme, on l'éteint au retour.
#
#  2. BROUILLARD PERMANENT (même effet, case « Strength Before Form »
#     remplie, ex. la Nuit permanente du Loup-garou) : comme l'Homme des
#     cavernes, on fait croire au jeu que c'est une vague de brouillard
#     AVANT qu'il prépare la vague. Il installe donc tout lui-même : halos
#     autour des joueurs (stat Visibilité), lumières des feux, structures,
#     explosions, et ce que les autres mods ajoutent (ex. la Lampe frontale
#     de Voyage au Centre de la Terre). Nous, on ne change que l'ÉPAISSEUR,
#     selon les crans remplis du « Trigger » (la lune), en douceur.
#
#  PAUSE : la cinématique de transformation met le jeu en pause, mais la
#  caméra du jeu continue de bouger (Pause Mode = Process dans main.tscn).
#  Le brouillard, lui, s'arrêtait : il ne suivait plus la caméra (zone
#  claire + rectangle noir pendant la cinématique). On le fait donc tourner
#  pendant la pause, comme la caméra (_ethtr_suivre_pendant_pause).
#
#  _initialize est une fonction ordinaire : on appelle la version du jeu avec
#  le point.
# =============================================================================

const ETHTR_FORME_BROUILLARD = preload("res://mods-unpacked/Ethinil-Transformations/content/formes/ethtr_forme_brouillard.gd")
# Vitesse à laquelle l'épaisseur rejoint sa nouvelle valeur (par seconde)
const ETHTR_VITESSE_FONDU = 1.5

var _ethtr_en_attente = false   # gardé caché, prêt à être allumé (cas 1)
var _ethtr_permanent = false    # brouillard toute la vague (cas 2)
var _ethtr_demandes = 0         # nombre de joueurs transformés qui le veulent
var _ethtr_force_forme = 1      # épaisseur demandée pendant la forme
var _ethtr_etait_vague_brouillard = false
var _ethtr_afficher_dans = 0   # images à attendre avant de montrer le brouillard


func _initialize():
	if _ethtr_brouillard_permanent():
		_ethtr_permanent = true
		_ethtr_etait_vague_brouillard = main._is_fog_wave
		# Avant le jeu : il prépare alors une vraie vague de brouillard
		main._is_fog_wave = true
		._initialize()
		_ethtr_suivre_pendant_pause()
		# Épaisseur de départ : celle du cran actuel de la lune
		_wave_fog_scale = _ethtr_echelle(_ethtr_force_cible())
		return
	if main._is_fog_wave or not _ethtr_brouillard_possible():
		._initialize()
		return
	_ethtr_en_attente = true
	fog_sprite.hide()


# Le brouillard (et ses lumières) continue de suivre la caméra pendant la
# pause de la cinématique. Le _process du jeu ne fait que placer et
# redimensionner : sans risque pendant une pause.
func _ethtr_suivre_pendant_pause() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS


# Formule du jeu (_change_fog_size) : vague 1 = le plus léger, 20 = le plus épais
static func _ethtr_echelle(vague_force: int) -> float:
	return 2.75 - 1.75 * (clamp(vague_force, 1, 20) / 20.0)


# Allume le brouillard de forme. vague_force = la vague dont on prend
# l'épaisseur (1 = le plus léger du jeu, 20 = le plus épais).
func ethtr_fog_on(vague_force: int) -> void:
	_ethtr_demandes += 1
	_ethtr_force_forme = vague_force
	if _ethtr_permanent:
		return  # déjà allumé : _process suit l'épaisseur
	if not _ethtr_en_attente or _ethtr_demandes > 1:
		return  # vraie vague de brouillard, ou déjà allumé
	_ethtr_etait_vague_brouillard = main._is_fog_wave
	main._is_fog_wave = true
	if player_lights.empty():
		# 1re fois de la vague : on laisse le jeu tout préparer (les halos de
		# lumière autour des joueurs, la taille…). SANS le point : on passe
		# par toute la chaîne d'extensions de ce script, y compris celles des
		# autres mods. Notre propre _initialize laisse passer, puisque main
		# croit maintenant à une vague de brouillard.
		_initialize()
	_ethtr_suivre_pendant_pause()
	_wave_fog_scale = _ethtr_echelle(vague_force)
	# Le Viewport vient de changer de taille : il lui faut une image ou deux
	# pour se redessiner. Montré tout de suite, on verrait un rectangle noir.
	fog_sprite.hide()
	_ethtr_afficher_dans = 2


func ethtr_fog_off() -> void:
	_ethtr_demandes = int(max(0, _ethtr_demandes - 1))
	if _ethtr_permanent:
		return  # le brouillard reste : _process reprend l'épaisseur de la lune
	if not _ethtr_en_attente or _ethtr_demandes > 0:
		return
	fog_sprite.hide()
	_ethtr_afficher_dans = 0
	main._is_fog_wave = _ethtr_etait_vague_brouillard


# Fonction « automatique » de Godot : appelée toute seule à chaque image (en
# plus de celle du jeu) ; on n'écrit donc PAS ._process(delta).
func _process(delta):
	if _ethtr_afficher_dans > 0:
		_ethtr_afficher_dans -= 1
		if _ethtr_afficher_dans == 0 and _ethtr_demandes > 0:
			fog_sprite.show()
	if _ethtr_permanent:
		# L'épaisseur glisse doucement vers celle du cran actuel
		var cible = _ethtr_echelle(_ethtr_force_cible())
		var pas = ETHTR_VITESSE_FONDU * delta
		if abs(cible - _wave_fog_scale) <= pas:
			_wave_fog_scale = cible
		else:
			_wave_fog_scale += pas * sign(cible - _wave_fog_scale)


# L'épaisseur voulue maintenant (brouillard permanent) : celle de la forme si
# un joueur est transformé, sinon celle du cran rempli de chaque joueur. En
# coop, le plus léger l'emporte (le brouillard est commun à tout l'écran).
func _ethtr_force_cible() -> int:
	if _ethtr_demandes > 0:
		return _ethtr_force_forme
	var force = 20
	for i in RunData.get_player_count():
		var liste = _ethtr_liste_permanente(i)
		if liste.empty():
			continue
		var p = -1.0
		if main != null and main.has_method("ethtr_progression"):
			p = main.ethtr_progression(i)
		var cran = 0
		if p > 0.0:
			cran = int(clamp(floor(p * liste.size()), 0, liste.size() - 1))
		force = int(min(force, liste[cran]))
	return force


# La liste « Strength Before Form » de ce joueur (vide = pas de permanent)
func _ethtr_liste_permanente(player_index: int) -> Array:
	var forme = _ethtr_forme(player_index)
	if forme != null and not forme.strength_before_form.empty():
		return forme.strength_before_form
	return []


func _ethtr_brouillard_permanent() -> bool:
	for i in RunData.get_player_count():
		if not _ethtr_liste_permanente(i).empty():
			return true
	return false


# Un joueur de la partie a-t-il une transformation avec l'effet Brouillard ?
func _ethtr_brouillard_possible() -> bool:
	for i in RunData.get_player_count():
		if _ethtr_forme(i) != null:
			return true
	return false


# L'effet de forme Brouillard de ce joueur (null s'il n'en a pas)
func _ethtr_forme(player_index: int):
	var perso = RunData.get_player_character(player_index)
	if perso == null:
		return null
	for effet in perso.effects:
		if not "form_effects" in effet:
			continue
		for forme in effet.form_effects:
			if forme is ETHTR_FORME_BROUILLARD:
				return forme
	return null
