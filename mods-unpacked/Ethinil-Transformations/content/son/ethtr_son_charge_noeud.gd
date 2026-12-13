extends Node

# =============================================================================
#  Le nœud qui joue le Son de charge d'UN joueur (réglages :
#  ethtr_son_charge.gd). Un par joueur, créé au début de chaque vague, détruit
#  avec la scène de combat.
#
#  Deux AudioStreamPlayer (l'équivalent d'un AudioSource Unity) lancés en
#  même temps : ils restent synchronisés, et on ne fait que régler leurs
#  volumes, leur hauteur et leur pause.
# =============================================================================

# Volume en dessous duquel on considère le son éteint (en dB)
const SILENCE = -60.0

var _main
var _player_index: int
var _r
var _doux: AudioStreamPlayer
var _fort: AudioStreamPlayer
var _p := 0.0        # remplissage suivi, lissé (0 à 1)
var _gain := 0.0     # 0 = éteint, 1 = allumé (pour les fondus)


func init(main, player_index: int, reglages) -> void:
	_main = main
	_player_index = player_index
	_r = reglages
	_doux = _lecteur(_r.soft_loop)
	if _r.strong_loop != null:
		_fort = _lecteur(_r.strong_loop)


func _lecteur(son: AudioStream) -> AudioStreamPlayer:
	# Sécurité : on force la boucle (les .ogg et .mp3 ont une case « loop »)
	if "loop" in son:
		son.loop = true
	var l = AudioStreamPlayer.new()
	l.stream = son
	l.bus = _r.bus
	l.volume_db = SILENCE
	add_child(l)
	return l


func _ready() -> void:
	# Lancés ensemble puis aussitôt en pause : ils partiront du même endroit
	for l in [_doux, _fort]:
		if l != null:
			l.play()
			l.stream_paused = true


func _process(delta: float) -> void:
	var en_charge = _main.ethtr_en_charge(_player_index)
	# Plus de chrono (fin de vague) : on se tait
	var chrono = _main.get("_wave_timer")
	if chrono != null and (chrono.is_stopped() or chrono.time_left <= 0.0):
		en_charge = false

	var cible = clamp(_main.ethtr_progression(_player_index), 0.0, 1.0)
	_p += (cible - _p) * min(1.0, delta / max(_r.follow_time, 0.01))
	var g_cible = 1.0 if en_charge else 0.0
	_gain = move_toward(_gain, g_cible, delta / max(_r.fade_time, 0.01))

	# Éteint et pas en charge : pause (la position dans la boucle est gardée)
	var eteint = _gain <= 0.0 and not en_charge
	for l in [_doux, _fort]:
		if l != null:
			l.stream_paused = eteint
	if eteint:
		return

	var volume = lerp(_r.volume_min, _r.volume_max, _p)
	var hauteur = lerp(_r.pitch_min, _r.pitch_max, _p)
	if _fort == null:
		_doux.volume_db = _db(_gain) + volume
		_doux.pitch_scale = hauteur
		return
	# Fondu croisé « à puissance constante » : cos / sin, pour que le volume
	# perçu ne creuse pas au milieu du mélange
	_doux.volume_db = _db(_gain * cos(_p * PI / 2.0)) + volume
	_fort.volume_db = _db(_gain * sin(_p * PI / 2.0)) + volume
	_doux.pitch_scale = hauteur
	_fort.pitch_scale = hauteur


# Un volume « linéaire » (0 à 1) en décibels, sans -infini à 0
func _db(lineaire: float) -> float:
	if lineaire <= 0.001:
		return SILENCE
	return max(SILENCE, linear2db(lineaire))
