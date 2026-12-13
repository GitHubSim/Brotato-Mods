extends "res://mods-unpacked/Ethinil-Transformations/content/declencheurs/ethtr_declencheur.gd"

# =============================================================================
#  Déclencheur « Jauge de temps » : une jauge qui se remplit toute seule avec
#  le temps passé dans la vague, découpée en crans. Pleine = transformation.
#
#  Exemple (la lune du Loup-garou) : 4 crans de 10 s, gardée d'une vague à
#  l'autre, remise à zéro au retour à la normale.
#
#  Pendant la forme, la jauge est GELÉE par défaut (le moteur n'interroge pas
#  le déclencheur d'une patate déjà transformée, seulement son « Return
#  Trigger »). « Fill While Transformed » la fait avancer en coulisse : avec
#  « Reset Mode = On Transformation », ce qui se remplit pendant la forme
#  compte pour la prochaine transformation (jauge pleine au début d'une
#  vague = transformation dès le début).
#
#  Pour faire une autre jauge (ennemis tués, matériaux ramassés…), on peut
#  copier ce script et remplacer temps() par evenement() ou par un signal :
#  l'indicateur, lui, n'a besoin que de progression().
# =============================================================================

enum ResetMode { ON_RETURN, ON_TRANSFORMATION, NEVER }

# Durée d'un cran, en secondes de vague
export(float) var seconds_per_step = 10.0
# Nombre de crans pour remplir la jauge
export(int, 1, 100) var step_count = 4
# Crans déjà remplis au début de la partie
export(int, 0, 100) var starting_step = 0
# true = ce qui est rempli reste d'une vague à l'autre ;
# false = la jauge repart de « Starting Step » à chaque vague
export(bool) var keep_between_waves = true
# Quand la jauge repart de « Starting Step »
export(ResetMode) var reset_mode = ResetMode.ON_RETURN
# Facultatif : « Seconds Per Step » qui dépend d'une stat du joueur (une
# ressource « Durée selon une stat », ethtr_duree_selon_stat.gd). Calculée
# quand la jauge repart. Vide = « Seconds Per Step ».
export(Resource) var seconds_per_step_by_stat = null
# Vitesse de remplissage PENDANT la forme (sans paliers seulement) :
# 0 = gelée, 0,5 = moitié moins vite, 1 = aussi vite qu'en forme humaine
export(float, 0, 2, 0.05) var fill_while_transformed = 0.0
# Secondes ajoutées à la jauge pour chaque arbre abattu par le joueur
# (0 = les arbres ne comptent pas). Seulement avant la forme : pendant la
# forme, le moteur n'écoute que le « Return Trigger ».
export(float, 0, 60, 0.5) var seconds_per_tree = 0.0
# true = les arbres abattus PENDANT la forme comptent aussi (pleine valeur),
# en coulisse : la jauge garde ces secondes pour la prochaine fois. À
# combiner avec « Reset Mode = On Transformation » (sinon le retour à la
# normale les efface).
export(bool) var trees_while_transformed = false
# Son joué chaque fois qu'un cran se remplit (ex. un quart de lune), avant
# la forme. Pas au dernier cran : la jauge pleine = la transformation, qui a
# sa propre cinématique. Vide = pas de son.
export(AudioStream) var step_sound = null
export(float, -40, 20, 0.5) var step_sound_volume_db = 0.0
# Jouer le son un peu AVANT que le cran se remplisse (en secondes de vague) :
# pratique pour un son qui monte, dont le moment fort tombe alors pile sur
# le cran. 0 = au moment où le cran se remplit. Si un arbre fait sauter la
# jauge, le son part tout de suite.
export(float, 0, 10, 0.05) var step_sound_lead = 0.0
# Baisse la musique pendant le son (en dB, ex. -15 ; 0 = ne touche pas à la
# musique), pendant « Step Sound Music Duck Seconds », puis la remet en
# douceur. Le bus « Music » du jeu, réglé par le joueur dans les options :
# on part toujours de SON réglage.
export(float, -40, 0, 0.5) var step_sound_music_duck_db = 0.0
export(float, 0, 10, 0.1) var step_sound_music_duck_seconds = 3.0

const ETHTR_META_MUSIQUE = "ethtr_musique_avant"
# Nombre d'étapes pour remettre la musique en douceur (0,1 s chacune)
const ETHTR_ETAPES_MUSIQUE = 8


# Durée d'un cran pour CE joueur (gardée dans son état)
func _pas(etat: Dictionary) -> float:
	return etat.get("pas", seconds_per_step)


func _total(etat: Dictionary) -> float:
	return max(0.01, _pas(etat) * step_count)


# L'état de CE joueur (voir la base : rien n'est gardé dans le .tres lui-même)
func _preparer(etat: Dictionary) -> void:
	if not etat.has("secondes"):
		_remettre(etat)


func _remettre(etat: Dictionary) -> void:
	# La durée selon la stat sera recalculée au prochain temps()
	etat.erase("pas")
	etat.secondes = min(starting_step, step_count) * _pas(etat)
	# Les crans déjà remplis au départ ne sonnent pas
	etat.son_cran = _crans(etat)


func evenement(nom: String, etat: Dictionary, _contexte: Dictionary) -> bool:
	_preparer(etat)
	match nom:
		"debut_vague":
			if not keep_between_waves:
				_remettre(etat)
			# Jauge déjà pleine (ex. remplie pendant que la patate était à terre)
			return etat.secondes >= _total(etat)
		"transformation":
			if reset_mode == ResetMode.ON_TRANSFORMATION:
				_remettre(etat)
		"return_trigger":
			if reset_mode == ResetMode.ON_RETURN:
				_remettre(etat)
		"arbre":
			if seconds_per_tree > 0.0:
				_avancer(etat, seconds_per_tree)
				return etat.secondes >= _total(etat)
	return false


func a_besoin_du_temps() -> bool:
	return true


func temps(delta: float, etat: Dictionary, contexte: Dictionary) -> bool:
	_preparer(etat)
	if seconds_per_step_by_stat != null and not etat.has("pas"):
		etat.pas = seconds_per_step_by_stat.valeur(contexte.get("player_index", 0))
	_avancer(etat, delta)
	return etat.secondes >= _total(etat)


# Ajoute des secondes AVANT la forme ; joue « Step Sound » quand un cran va
# se remplir (« Step Sound Lead » secondes avant), sauf le dernier. Un seul
# son par cran : « son_cran » = le dernier cran annoncé.
func _avancer(etat: Dictionary, secondes: float) -> void:
	etat.secondes = min(etat.secondes + secondes, _total(etat))
	if step_sound == null:
		return
	var annonce = int(etat.get("son_cran", 0))
	var a_jouer = false
	for cran in range(annonce + 1, step_count):
		if etat.secondes >= cran * _pas(etat) - step_sound_lead:
			annonce = cran
			a_jouer = true
	if a_jouer:
		etat.son_cran = annonce
		SoundManager.play(step_sound, step_sound_volume_db, 0.0, true)
		_baisser_musique()


# La musique baisse d'un coup, puis remonte en douceur. Si elle est déjà
# baissée (deux crans très proches), on ne recommence pas.
func _baisser_musique() -> void:
	if step_sound_music_duck_db >= 0.0:
		return
	var bus = AudioServer.get_bus_index("Music")
	var arbre = Engine.get_main_loop()
	if bus < 0 or not arbre is SceneTree or AudioServer.has_meta(ETHTR_META_MUSIQUE):
		return
	var avant = AudioServer.get_bus_volume_db(bus)
	AudioServer.set_meta(ETHTR_META_MUSIQUE, avant)
	AudioServer.set_bus_volume_db(bus, avant + step_sound_music_duck_db)
	for i in range(1, ETHTR_ETAPES_MUSIQUE + 1):
		var part = float(i) / ETHTR_ETAPES_MUSIQUE
		var minuteur = arbre.create_timer(step_sound_music_duck_seconds + 0.1 * i, true)
		var _e = minuteur.connect("timeout", self, "_remonter_musique", [bus, avant + step_sound_music_duck_db * (1.0 - part), i == ETHTR_ETAPES_MUSIQUE])


func _remonter_musique(bus: int, volume: float, fini: bool) -> void:
	if not AudioServer.has_meta(ETHTR_META_MUSIQUE):
		return
	if fini:
		AudioServer.set_bus_volume_db(bus, AudioServer.get_meta(ETHTR_META_MUSIQUE))
		AudioServer.remove_meta(ETHTR_META_MUSIQUE)
	else:
		AudioServer.set_bus_volume_db(bus, volume)


# Crans remplis en coulisse pendant la forme : on ne les annoncera pas
func _taire_crans(etat: Dictionary) -> void:
	etat.son_cran = int(max(etat.get("son_cran", 0), _crans(etat)))


# Nombre de crans remplis
func _crans(etat: Dictionary) -> int:
	return int(floor(etat.secondes / max(0.01, _pas(etat)) + 0.0001))


func temps_pendant_forme(delta: float, etat: Dictionary, contexte: Dictionary) -> void:
	if fill_while_transformed <= 0.0:
		return
	_preparer(etat)
	if seconds_per_step_by_stat != null and not etat.has("pas"):
		etat.pas = seconds_per_step_by_stat.valeur(contexte.get("player_index", 0))
	etat.secondes = min(etat.secondes + delta * fill_while_transformed, _total(etat))
	_taire_crans(etat)


func evenement_pendant_forme(nom: String, etat: Dictionary, _contexte: Dictionary) -> void:
	if nom == "arbre" and trees_while_transformed and seconds_per_tree > 0.0:
		_preparer(etat)
		etat.secondes = min(etat.secondes + seconds_per_tree, _total(etat))
		_taire_crans(etat)


# Continue (0,37…) : l'indicateur s'occupe de l'arrondir aux crans s'il veut
func progression(etat: Dictionary, _contexte: Dictionary) -> float:
	_preparer(etat)
	return etat.secondes / _total(etat)
