extends Node

# =============================================================================
#  Le nœud qui fait la Téléportation éclair d'UN joueur (un par joueur en
#  coop). Créé au début de chaque vague par l'extension main.gd du mod, il
#  disparaît avec la scène de combat à la fin de la vague.
#
#  Il écoute le signal « took_damage » de la patate (le même que le jeu
#  émet pour chaque coup, esquivé ou non). Si c'est une ESQUIVE et que le
#  délai est passé : on téléporte.
# =============================================================================

const TRAITS = preload("res://mods-unpacked/Ethinil-SuperGuerrier/content/teleportation/ethsg_traits.gd")

var _main
var _player_index: int
var _r              # les réglages (ethsg_effet_teleportation.gd)
var _joueur
var _hasard = RandomNumberGenerator.new()
var _pret_dans := 0.0   # secondes avant de pouvoir se re-téléporter
var _alpha_avant := 1.0 # la transparence de la patate avant de disparaître


func init(main, player_index: int, reglages, joueur) -> void:
	_main = main
	_player_index = player_index
	_r = reglages
	_joueur = joueur
	_hasard.randomize()
	joueur.connect("took_damage", self, "_touche")


func _process(delta: float) -> void:
	if _pret_dans > 0.0:
		_pret_dans -= delta


# Les 10 arguments du signal « took_damage » (voir unit.gd). Seul « esquive »
# nous intéresse.
func _touche(_unit, _value, _recul, _critique, esquive, _protege, _armure, _args, _type, _un_coup) -> void:
	if not esquive or _pret_dans > 0.0:
		return
	if not is_instance_valid(_joueur) or _joueur.dead:
		return
	_pret_dans = _r.cooldown
	# On est en plein calcul des coups (physique) : on attend la fin de
	# l'image pour déplacer la patate, c'est plus sûr (call_deferred)
	call_deferred("_teleporter")


func _teleporter() -> void:
	if not is_instance_valid(_joueur) or _joueur.dead:
		return
	var depart: Vector2 = _joueur.global_position
	var arrivee = _choisir_destination(depart)

	# Le centre de la patate : son nœud « Animation » est 24 px au-dessus
	# de ses pieds (on le lit plutôt que de l'écrire en dur)
	var centre = Vector2(0, -24)
	var anim = _joueur.get("_animation_node")
	if anim != null:
		centre = anim.position

	# Couleur des cheveux actuels (fonction publique de Transformations)
	var couleur = _r.base_color
	if _main.has_method("ethtr_couleur_actuelle"):
		couleur = _main.ethtr_couleur_actuelle(_player_index, _r.base_color)

	_traits(depart + centre, false, couleur)
	_joueur.global_position = arrivee
	# Compte comme un mouvement : la Concentration fait une pause, les
	# matériaux en lévitation retombent
	if _main.has_method("ethtr_signaler_mouvement"):
		_main.ethtr_signaler_mouvement(_player_index)

	_son()

	# Invisible le temps du « voyage » (modulate.a = transparence de la
	# patate ET de ses enfants : armes, aura…)
	if _joueur.modulate.a > 0.0:
		_alpha_avant = _joueur.modulate.a
	_joueur.modulate.a = 0.0
	# Pendant le « voyage », le joueur ne peut pas se déplacer : unit.gd lit
	# la manette / le clavier seulement si _can_move est vrai
	_joueur._can_move = false
	# false = ces minuteurs s'arrêtent pendant la pause, comme le jeu
	var debut_traits = max(0.0, _r.hidden_time - _r.appear_time)
	get_tree().create_timer(debut_traits, false).connect("timeout", self, "_traits_arrivee", [centre, couleur])
	get_tree().create_timer(_r.hidden_time, false).connect("timeout", self, "_reapparaitre")


func _traits_arrivee(centre: Vector2, couleur: Color) -> void:
	if is_instance_valid(_joueur):
		_traits(_joueur.global_position + centre, true, couleur)


func _reapparaitre() -> void:
	if not is_instance_valid(_joueur):
		return
	_joueur.modulate.a = _alpha_avant
	# On rend les commandes, sauf si le jeu les a coupées entre-temps (mort,
	# fin de vague : « cleaning_up »)
	if not _joueur.dead and not _joueur.cleaning_up:
		_joueur._can_move = true
	# Immobile pendant le voyage : on resignale le mouvement, sinon la
	# Concentration croirait qu'il s'est concentré pendant sa disparition
	if _main.has_method("ethtr_signaler_mouvement"):
		_main.ethtr_signaler_mouvement(_player_index)
	# Le flash blanc du jeu (celui des coups reçus, dans unit.gd)
	if _joueur.has_method("flash"):
		_joueur.flash()


func _traits(ou: Vector2, arrivee: bool, couleur: Color) -> void:
	var n = TRAITS.new()
	n.init(_r, arrivee, couleur)
	_main.add_child(n)
	n.global_position = ou


# Le son, un peu différent à chaque fois. SoundManager est le singleton du
# jeu : play(son, volume en dB, variation du pitch). Il tire lui-même le
# pitch entre 1 - variation et 1 + variation.
func _son() -> void:
	if _r.sound == null:
		return
	var volume = _r.sound_volume - _hasard.randf_range(0.0, _r.volume_variation)
	SoundManager.play(_r.sound, volume, _r.pitch_variation, true)


# -----------------------------------------------------------------------------
#  Le choix de l'endroit (voir les règles dans ethsg_effet_teleportation.gd)
# -----------------------------------------------------------------------------

func _choisir_destination(depart: Vector2) -> Vector2:
	var mini: Vector2 = ZoneService.current_zone_min_position
	var maxi: Vector2 = ZoneService.current_zone_max_position
	var marge = Vector2(_r.arena_margin, _r.arena_margin)
	var ennemis = []
	var spawner = _main.get("_entity_spawner")
	if spawner != null:
		# false = sans les ennemis charmés (ils sont de notre côté)
		ennemis = spawner.get_all_enemies(false)

	var meilleur = depart
	var meilleur_score = -INF
	var plus_sur = depart          # le plus loin des monstres, murs compris
	var plus_sur_danger = -INF
	var hors_mur_ok = false        # un point loin des murs a assez de marge ?
	for _i in int(max(1, _r.candidates)):
		var angle = _hasard.randf() * TAU
		var dist = _hasard.randf_range(_r.min_distance, _r.max_distance)
		var p = depart + Vector2(cos(angle), sin(angle)) * dist
		if maxi != Vector2.ZERO:
			p.x = clamp(p.x, mini.x + marge.x, maxi.x - marge.x)
			p.y = clamp(p.y, mini.y + marge.y, maxi.y - marge.y)
		var danger = _distance_monstre(p, ennemis)
		var mur = _pres_du_mur(p, mini, maxi)
		var score = danger - (_r.wall_penalty if mur else 0.0)
		if score > meilleur_score:
			meilleur_score = score
			meilleur = p
		if danger > plus_sur_danger:
			plus_sur_danger = danger
			plus_sur = p
		if not mur and danger >= _r.danger_distance:
			hors_mur_ok = true
	# Tous les points loin des murs sont trop dangereux : le mur, tant pis
	return meilleur if hors_mur_ok else plus_sur


# Distance au monstre le plus proche (très grande s'il n'y en a aucun)
func _distance_monstre(p: Vector2, ennemis: Array) -> float:
	var mini2 = 1e12
	for e in ennemis:
		if is_instance_valid(e) and not e.dead:
			mini2 = min(mini2, p.distance_squared_to(e.global_position))
	return sqrt(mini2)


func _pres_du_mur(p: Vector2, mini: Vector2, maxi: Vector2) -> bool:
	if maxi == Vector2.ZERO:
		return false
	var d = min(min(p.x - mini.x, maxi.x - p.x), min(p.y - mini.y, maxi.y - p.y))
	return d < _r.wall_distance
