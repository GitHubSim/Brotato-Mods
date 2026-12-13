extends Node

# =============================================================================
#  Lecteur de cinématique (bibliothèque Transformations)
#
#  Créé par le moteur (extensions/main.gd) au moment d'une transformation.
#  Il lit une recette (ethtr_cinematique.gd) et :
#    1. met le jeu en pause si la recette le demande ;
#    2. crée les couches du fond et lance l'animation de la patate ;
#    3. à chaque image, fait avancer les couches (u de 0 à 1) ;
#    4. à la bascule : change le visage, prévient les couches ;
#    5. à la fin : remet la patate comme avant, relance le jeu, se supprime.
#
#  _process tourne malgré la pause grâce à PAUSE_MODE_PROCESS (même réglage
#  que « Pause Mode = Process » dans l'Inspecteur).
# =============================================================================

var _joueurs: Array = []   # les nœuds Player transformés
var _effets: Array = []    # leur effet Transformation (même ordre)
var _recette = null        # la ressource EthtrCinematique
var _longue: bool = true
var _ctx: Dictionary = {}
var _temps: float = 0.0
var _duree: float = 1.0
var _bascule_faite: bool = false
var _jingle_joue = false
# Couleurs pour les couches (« Color Source » : Before / After). Données par
# le moteur avant d'ajouter le lecteur à la scène ; blanc par défaut.
var couleur_avant = Color(1, 1, 1, 1)
var couleur_apres = Color(1, 1, 1, 1)
var _couches: Array = []   # [ressource, nœud] pour chaque couche
var _origines: Array = []  # [anim, rotation, scale, modulate, z_index] par joueur
var _tween: Tween


func init(joueurs: Array, effets: Array, recette, longue: bool) -> void:
	_joueurs = joueurs
	_effets = effets
	_recette = recette
	_longue = longue


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	if _recette.pause:
		get_tree().paused = true

	_duree = max(0.05, _recette.long_duration if _longue else _recette.short_duration)
	var centre = Vector2.ZERO
	if not _joueurs.empty() and is_instance_valid(_joueurs[0]):
		centre = _joueurs[0].global_position
	_ctx = {
		"lecteur": self,
		"scene": get_parent(),
		"joueurs": _joueurs,
		"centre": centre,
		"longue": _longue,
		"duree": _duree,
		"switch_point": _recette.switch_point,
		"potato_z": _recette.potato_z,
		"couleur_avant": couleur_avant,
		"couleur_apres": couleur_apres,
	}

	# Les couches du fond
	for couche in _recette.layers:
		if couche == null:
			continue
		var noeud = couche.creer(_ctx)
		if noeud != null:
			add_child(noeud)
			_couches.append([couche, noeud])

	# La patate
	_tween = Tween.new()
	add_child(_tween)
	for joueur in _joueurs:
		if not is_instance_valid(joueur) or not joueur.has_node("Animation"):
			continue
		var anim: Node2D = joueur.get_node("Animation")
		_origines.append([anim, anim.rotation, anim.scale, anim.modulate, anim.z_index])
		anim.z_index = _recette.potato_z
		if _recette.potato_animation != null:
			_recette.potato_animation.preparer(anim, _tween, _ctx)

	if _recette.jingle != null and _recette.jingle_at <= 0.0:
		_jouer_jingle(_recette.jingle)
		_jingle_joue = true

	_tween.start()


func _process(delta: float) -> void:
	_temps += delta
	var u = clamp(_temps / _duree, 0.0, 1.0)

	for paire in _couches:
		paire[0].mettre_a_jour(paire[1], u, _temps, _ctx)
	if _recette.potato_animation != null:
		for o in _origines:
			if is_instance_valid(o[0]):
				_recette.potato_animation.mettre_a_jour(o[0], u, _ctx)

	if not _jingle_joue and _recette.jingle != null and u >= _recette.jingle_at:
		_jingle_joue = true
		_jouer_jingle(_recette.jingle)

	if not _bascule_faite and u >= _recette.switch_point:
		_bascule_faite = true
		for paire in _couches:
			paire[0].switch_point(paire[1], _ctx)
		# L'apparence change, cachée par l'éclat
		for i in _joueurs.size():
			if is_instance_valid(_joueurs[i]):
				_effets[i].changer_visage(_joueurs[i]._item_appearances, true)

	if _temps >= _duree:
		_fin()


func _fin() -> void:
	set_process(false)
	# On remet la patate exactement comme avant
	for o in _origines:
		var anim = o[0]
		if is_instance_valid(anim) and _recette.potato_animation != null:
			_recette.potato_animation.finir(anim, _ctx)
		if is_instance_valid(anim):
			anim.rotation = o[1]
			anim.scale = o[2]
			anim.modulate = o[3]
			anim.z_index = o[4]
	if _recette.pause:
		get_tree().paused = false
	queue_free()


# Le jingle joue en entier, même si la cinématique est plus courte : son
# lecteur est rangé dans la scène de combat (pas dans la cinématique, qui se
# supprime à la fin) et se supprime quand le son est fini. Bus « Sound » :
# celui des bruitages du jeu, le réglage de volume des effets s'applique.
func _jouer_jingle(son: AudioStream) -> void:
	# Godot fait boucler les MP3 par défaut : on coupe la boucle
	if "loop" in son:
		son.loop = false
	var lecteur = AudioStreamPlayer.new()
	lecteur.stream = son
	lecteur.bus = "Sound"
	lecteur.volume_db = _recette.jingle_volume_db
	lecteur.pause_mode = Node.PAUSE_MODE_PROCESS
	get_parent().add_child(lecteur)
	lecteur.connect("finished", lecteur, "queue_free")
	lecteur.play()
