extends Node2D

# =============================================================================
#  LE TOURBILLON DE LA RAGE : ce qu'on VOIT pendant la rage du Berserker.
#
#  Créé par extensions/player.gd quand la rage commence (enfant du joueur,
#  ajouté en DERNIER), supprimé quand elle finit.
#
#  1. La TOUPIE : le Berserker tourne sur lui-même, comme la Magical Girl
#     (Transformations, style « Pirouette ») : on imite une rotation autour
#     d'un axe vertical en écrasant l'image en largeur, scale.x = cos(angle).
#     Problème : les animations du jeu (idle, marche) écrivent AUSSI
#     Animation.scale à chaque image. Astuce : ce nœud est le dernier enfant
#     du joueur, donc son _process passe APRÈS l'AnimationPlayer (Godot
#     traite les enfants dans l'ordre). On part de la valeur que l'animation
#     vient d'écrire, et on la multiplie.
#  2. La TORNADE : des arcs de vent rouge sombre qui tournent autour de lui
#     (dessinés : draw_arc), plus de la poussière et des braises qui
#     tournoient (CPUParticles2D, orbit_velocity).
#
#  3. Le SON : ethbk_rage_tourbillon.ogg (des « vouf » réguliers), joué en
#     boucle tant que dure la rage. C'est un extrait du son fourni par
#     Ethinil (spin.mp3), coupé pile sur 10 cycles avec un fondu de 30 ms au
#     raccord : la boucle ne s'entend pas. En .ogg : Godot 3 boucle les .ogg
#     sans le petit blanc qu'ajoutent souvent les .mp3.
#
#  RÉGLAGES : les constantes ci-dessous.
# =============================================================================

const TOURS_PAR_SECONDE = 2.5       # vitesse de la toupie
const ARCS = 6                      # nombre d'arcs de vent
const RAYON_MIN = 34.0              # le plus petit arc (px)
const RAYON_MAX = 92.0              # le plus grand
const COULEUR_VENT = Color(0.55, 0.05, 0.08)
const COULEUR_VENT_CLAIR = Color(1.0, 0.45, 0.4)
const SON = preload("res://mods-unpacked/Ethinil-Berserker/content/rage/ethbk_rage_tourbillon.ogg")
const VOLUME_DB = -4.0

var _joueur = null
var _anim: Node2D = null
var _angle = 0.0
var _t = 0.0
var _largeur_base = 1.0
var _derniere_ecrite = INF
var _arcs = []   # {rayon, vitesse, longueur, phase, epaisseur}
var _poussiere: CPUParticles2D


func init(joueur) -> void:
	_joueur = joueur
	_anim = joueur._animation


func _ready() -> void:
	z_index = 1
	for i in ARCS:
		var k = float(i) / max(1, ARCS - 1)
		_arcs.append({
			"rayon": lerp(RAYON_MIN, RAYON_MAX, k),
			# Les arcs du centre tournent plus vite (comme un vrai tourbillon)
			"vitesse": lerp(11.0, 6.0, k) * (1.0 + rand_range(-0.1, 0.1)),
			"longueur": rand_range(1.2, 2.2),
			"phase": rand_range(0.0, TAU),
			"epaisseur": lerp(4.0, 2.0, k),
		})
	# Poussière et braises qui tournoient en montant
	_poussiere = CPUParticles2D.new()
	_poussiere.amount = 36
	_poussiere.lifetime = 0.9
	_poussiere.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_poussiere.emission_sphere_radius = RAYON_MAX * 0.8
	_poussiere.gravity = Vector2(0, -40)
	_poussiere.orbit_velocity = 1.6
	_poussiere.radial_accel = -30.0
	_poussiere.scale_amount = 3.0
	_poussiere.scale_amount_random = 0.6
	var degrade = Gradient.new()
	degrade.set_color(0, Color(1.0, 0.5, 0.3, 0.0))
	degrade.set_color(1, Color(0.3, 0.02, 0.04, 0.0))
	degrade.add_point(0.2, Color(1.0, 0.45, 0.3, 0.9))
	degrade.add_point(0.7, Color(0.6, 0.05, 0.08, 0.7))
	_poussiere.color_ramp = degrade
	add_child(_poussiere)
	if is_instance_valid(_anim):
		_largeur_base = _anim.scale.x
	# Le son, en boucle (il s'arrête tout seul quand ce nœud est supprimé)
	var lecteur = AudioStreamPlayer.new()
	var flux = SON.duplicate()
	flux.loop = true
	lecteur.stream = flux
	lecteur.bus = "Sound"
	lecteur.volume_db = VOLUME_DB
	add_child(lecteur)
	lecteur.play()


func _process(delta: float) -> void:
	_t += delta
	_angle += TAU * TOURS_PAR_SECONDE * delta
	if is_instance_valid(_anim):
		# Si l'animation du jeu a réécrit scale.x depuis la dernière image, on
		# repart de sa valeur ; sinon, de la largeur retenue
		if not is_equal_approx(_anim.scale.x, _derniere_ecrite):
			_largeur_base = _anim.scale.x
		_derniere_ecrite = _largeur_base * cos(_angle)
		_anim.scale.x = _derniere_ecrite
	update()


func _draw() -> void:
	for a in _arcs:
		var debut = a.phase + _t * a.vitesse
		# Deux traits : un large et sombre, un fin et plus clair dessus
		draw_arc(Vector2.ZERO, a.rayon, debut, debut + a.longueur, 18, Color(COULEUR_VENT.r, COULEUR_VENT.g, COULEUR_VENT.b, 0.35), a.epaisseur * 2.0)
		draw_arc(Vector2.ZERO, a.rayon, debut + 0.2, debut + a.longueur * 0.8, 14, Color(COULEUR_VENT_CLAIR.r, COULEUR_VENT_CLAIR.g, COULEUR_VENT_CLAIR.b, 0.4), max(1.0, a.epaisseur * 0.5))


# La rage est finie : la patate reprend sa largeur
func _exit_tree() -> void:
	if is_instance_valid(_anim):
		_anim.scale.x = _largeur_base
