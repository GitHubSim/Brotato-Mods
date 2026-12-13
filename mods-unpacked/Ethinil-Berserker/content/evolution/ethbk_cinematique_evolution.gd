extends Control

# =============================================================================
#  CINÉMATIQUE D'ÉVOLUTION de la hache-démon (façon ouverture de booster).
#
#  Posée par la fenêtre d'évolution (ethbk_fenetre_evolution.gd) par-dessus
#  elle-même, après « Confirmer ». La fenêtre couvre tout l'écran en solo,
#  et la colonne du joueur en coop : la cinématique prend la même place.
#
#  La chorégraphie (calme -> tension -> compression -> rupture -> révélation),
#  calée sur les deux sons :
#    0    -> T_EVEIL      ÉVEIL : le fond s'assombrit, l'ancienne hache
#                         flotte, des particules convergent vers elle
#    T_EVEIL -> T_SUSPENSION  SURCHARGE : elle tremble de plus en plus, des
#                         éclairs rouges ET mauves (elle est maudite) la
#                         frappent, un tourbillon se resserre, elle s'écrase
#                         et s'étire (squash & stretch)
#    T_SUSPENSION -> T_RUPTURE  un instant figée (l'anticipation)
#    T_RUPTURE            RUPTURE : un anneau de flammes rouges jaillit
#                         (pas de flash blanc), des éclats, une secousse ;
#                         au milieu, la SILHOUETTE noire de la nouvelle
#                         hache, toute petite (1/8 de sa taille)
#    T_SON_REVELATION     « duun duuuun duuuuuun » commence (un temps
#                         après la rupture, pour qu'on voie la silhouette)
#    T_COUPS              RÉVÉLATION, un palier par coup, et à chaque coup
#                         elle double de taille :
#                         1) en couleur, 1/4, penchée à +45°
#                         2) 1/2, penchée à -45° (elle a tourné de -90°)
#                         3) taille et angle normaux (+45°), aura
#    -> T_FIN             braises ; puis tout s'efface et on voit la fiche
#  Une touche, un clic ou un bouton de manette : on saute à la fin.
#  En coop, seulement les touches/boutons DE CE JOUEUR (voir _input) : si
#  4 Berserker évoluent en même temps, chacun passe la sienne.
#
#  Stade 5 (« apaisée ») : même chorégraphie, mais le rouge devient doré et
#  le mauve blanc : la malédiction se lève.
#
#  Godot :
#  - Tout est créé en code (pas de .tscn) : un fond (ColorRect), la scène
#    (un Control qu'on secoue), les deux haches (TextureRect), deux nœuds de
#    dessin (halo derrière, éclairs devant) et 6 systèmes de particules.
#  - CPUParticles2D plutôt que Particles2D : calculées par le processeur, elles
#    marchent partout (aussi sur les PC qui utilisent GLES2).
#    Unity : un ParticleSystem.
#  - L'anneau de flammes : des centaines de grosses taches floues (une
#    texture « tache douce » fabriquée en code, _texture_tache), en mélange
#    ADDITIF (les couleurs s'additionnent, ça brille là où elles se
#    superposent), lancées vers l'extérieur puis freinées : elles s'arrêtent
#    toutes à peu près au même rayon -> un anneau irrégulier, qui ondule.
#  - L'animation est une « timeline en code » : un temps _t qui avance dans
#    _process, et chaque phase commence à une constante T_… (comme la
#    morsure). Pour régler le rythme : les constantes ci-dessous.
# =============================================================================

signal finie

const SON_MONTEE = preload("res://mods-unpacked/Ethinil-Berserker/content/evolution/ethbk_evolution_montee.mp3")
const SON_REVELATION = preload("res://mods-unpacked/Ethinil-Berserker/content/evolution/ethbk_evolution_revelation.mp3")

# La montée commence par 0,8 s de silence : on la lance plus loin. Son pic
# (6,3 s dans le fichier) tombe alors sur la rupture (5,5 s).
const MONTEE_DEBUT = 0.8
const T_EVEIL = 1.5
const T_SUSPENSION = 5.25
const T_RUPTURE = 5.5
# Le « duun duuuun duuuuuun » part 0,4 s après la rupture : le temps de
# voir la silhouette. Ses 3 coups sont à 0,08 / 0,52 / 0,96 s du début du
# son (mesurés sur le fichier) ; sa dernière note tient jusqu'à ~3,7 s.
const T_SON_REVELATION = 5.9
const T_COUPS = [5.98, 6.42, 6.86]
const T_FIN = 9.2
const DUREE_EFFACEMENT = 0.5

# Les 4 états de la nouvelle hache : la silhouette (à la rupture), puis un
# par coup. Taille (1 = normale ; elle double à chaque fois) et angle (°)
const ETATS_TAILLE = [0.125, 0.25, 0.5, 1.0]
const ETATS_ANGLE = [0.0, 45.0, -45.0, 0.0]
# Le « pop » à chaque coup : la hache arrive 30 % plus grande et se pose
# en 0,15 s
const POP = 0.3
const DUREE_POP = 0.15

# Couleurs : hache maudite (stades 2 à 4) ou apaisée (stade 5)
const COULEUR_MAUDITE = Color(0.9, 0.06, 0.12)
const COULEUR_MAUDITE_2 = Color(0.62, 0.15, 0.85)
const COULEUR_APAISEE = Color(1.0, 0.82, 0.35)
const COULEUR_APAISEE_2 = Color(1.0, 1.0, 0.9)

var player_index = 0
var _icone_avant: Texture = null
var _icone_apres: Texture = null
var _apaisee = false
var _c1: Color
var _c2: Color

var _t = 0.0
var _rupture_faite = false
var _son_joue = false
var _coup = 0              # dernier état de la nouvelle hache montré (0 à 4)
var _t_coup = 0.0          # moment où il est apparu
var _fini = false
var _taille = 200.0
var _centre = Vector2.ZERO
var _prochain_eclair = 0.0
var _eclairs = []          # éclairs : { pts, branches, couleur }
var _secousse = 0.0        # force de la secousse d'écran (en px)

var _voile: ColorRect
var _scene: Control
var _avant: TextureRect
var _apres: TextureRect
var _fond: Node2D          # dessin derrière les haches (halo)
var _dessin: Node2D        # dessin devant (éclairs)
var _flash: ColorRect
var _convergence: CPUParticles2D
var _tourbillon: CPUParticles2D
var _flammes: CPUParticles2D
var _explosion: CPUParticles2D
var _braises: CPUParticles2D
var _lecteur_montee: AudioStreamPlayer


# Un nœud qui dessine. Une classe interne : on en met un DERRIÈRE les haches
# (le halo) et un DEVANT (les éclairs qui la frappent) ; dans Godot, l'ordre
# des enfants décide de qui est dessiné par-dessus.
class Dessin extends Node2D:
	var cine = null
	var devant = false

	func _draw() -> void:
		cine._dessiner(self, devant)


func init(p: int, icone_avant: Texture, icone_apres: Texture, apaisee: bool) -> void:
	player_index = p
	_icone_avant = icone_avant
	_icone_apres = icone_apres
	_apaisee = apaisee
	_c1 = COULEUR_APAISEE if apaisee else COULEUR_MAUDITE
	_c2 = COULEUR_APAISEE_2 if apaisee else COULEUR_MAUDITE_2


func _ready() -> void:
	set_anchors_and_margins_preset(Control.PRESET_WIDE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_taille = min(rect_size.x, rect_size.y) * 0.36
	_centre = rect_size / 2.0

	_voile = ColorRect.new()
	_voile.color = Color(0.02, 0.0, 0.03, 0.0)
	_voile.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_voile)

	_scene = Control.new()
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.rect_size = rect_size
	add_child(_scene)

	# Derrière : le halo
	_fond = _nouveau_dessin(false)

	_convergence = _particules(60, 0.6)
	_convergence.emission_sphere_radius = _taille * 1.1
	_convergence.radial_accel = -_taille * 1.1 * 5.5
	_tourbillon = _particules(50, 0.8)
	_tourbillon.emission_sphere_radius = _taille * 0.9
	_tourbillon.orbit_velocity = 1.3
	_tourbillon.radial_accel = -_taille * 1.2

	# L'anneau de flammes (voir l'en-tête)
	_flammes = _particules(320, 1.2)
	_flammes.one_shot = true
	_flammes.explosiveness = 0.95
	_flammes.texture = _texture_tache()
	var additif = CanvasItemMaterial.new()
	additif.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_flammes.material = additif
	_flammes.emission_sphere_radius = _taille * 0.15
	_flammes.spread = 180.0
	_flammes.initial_velocity = _taille * 4.2
	_flammes.initial_velocity_random = 0.3
	# Freinage : à 4,2 × taille de vitesse et 5 × taille de freinage, elles
	# s'arrêtent vers 1,75 × taille du centre (v² / 2 × freinage)
	_flammes.damping = _taille * 5.0
	# Poussée de côté au hasard : les flammes se tordent
	_flammes.tangential_accel = _taille * 0.6
	_flammes.tangential_accel_random = 1.0
	# Et elles montent un peu, comme du feu
	_flammes.gravity = Vector2(0, -_taille * 0.5)
	# Taille : texture de 64 px -> taches de 0,12 à 0,3 × taille, qui gonflent
	_flammes.scale_amount = _taille * 0.2 / 64.0
	_flammes.scale_amount_random = 0.6
	var gonfle = Curve.new()
	gonfle.add_point(Vector2(0, 0.5))
	gonfle.add_point(Vector2(1, 1.4))
	_flammes.scale_amount_curve = gonfle
	var feu = Gradient.new()
	var chaud = _c1.linear_interpolate(Color(1, 0.75, 0.4), 0.5)
	feu.set_color(0, Color(chaud.r, chaud.g, chaud.b, 0.9))
	feu.set_color(1, Color(_c1.r * 0.4, _c1.g * 0.3, _c1.b * 0.3, 0.0))
	feu.add_point(0.35, Color(_c1.r, _c1.g, _c1.b, 0.75))
	_flammes.color_ramp = feu

	_explosion = _particules(60, 1.1)
	_explosion.one_shot = true
	_explosion.explosiveness = 1.0
	_explosion.emission_sphere_radius = _taille * 0.2
	_explosion.spread = 180.0
	_explosion.initial_velocity = _taille * 3.6
	_explosion.initial_velocity_random = 0.6
	_explosion.damping = _taille * 2.0
	_explosion.gravity = Vector2(0, _taille * 1.6)
	_explosion.scale_amount = 4.0
	_braises = _particules(24, 1.6)
	_braises.emission_sphere_radius = _taille * 0.55
	_braises.gravity = Vector2(0, -_taille * 0.35)

	_avant = _hache(_icone_avant)
	_apres = _hache(_icone_apres)
	_apres.visible = false

	# Devant : les éclairs
	_dessin = _nouveau_dessin(true)

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

	_lecteur_montee = AudioStreamPlayer.new()
	_lecteur_montee.stream = SON_MONTEE
	_lecteur_montee.bus = "Sound"
	add_child(_lecteur_montee)
	_lecteur_montee.play(MONTEE_DEBUT)
	_convergence.emitting = true


func _nouveau_dessin(devant: bool) -> Node2D:
	var d = Dessin.new()
	d.cine = self
	d.devant = devant
	d.position = _centre
	_scene.add_child(d)
	return d


# Une hache au centre (image de l'arme, grande)
func _hache(icone: Texture) -> TextureRect:
	var r = TextureRect.new()
	r.texture = icone
	r.expand = true
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.rect_size = Vector2(_taille, _taille)
	# Le pivot au centre : c'est autour de lui que la hache grandit et tourne
	r.rect_pivot_offset = r.rect_size / 2.0
	r.rect_position = _centre - r.rect_size / 2.0
	_scene.add_child(r)
	return r


# Un système de particules centré, aux couleurs de la cinématique : les
# grains naissent transparents, brillent, puis s'éteignent (color_ramp)
func _particules(nombre: int, vie: float) -> CPUParticles2D:
	var p = CPUParticles2D.new()
	p.amount = nombre
	p.lifetime = vie
	p.emitting = false
	p.position = _centre
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.gravity = Vector2.ZERO
	p.scale_amount = 3.5
	p.scale_amount_random = 0.5
	var degrade = Gradient.new()
	degrade.set_color(0, Color(_c2.r, _c2.g, _c2.b, 0.0))
	degrade.set_color(1, Color(_c1.r, _c1.g, _c1.b, 0.0))
	degrade.add_point(0.25, _c2)
	degrade.add_point(0.7, _c1)
	p.color_ramp = degrade
	_scene.add_child(p)
	return p


# Une « tache douce » de 64 × 64 : blanche et opaque au centre, transparente
# au bord. Fabriquée pixel par pixel (Image), puis transformée en texture.
func _texture_tache() -> ImageTexture:
	var img = Image.new()
	img.create(64, 64, false, Image.FORMAT_RGBA8)
	img.lock()
	for x in 64:
		for y in 64:
			var d = Vector2(x - 31.5, y - 31.5).length() / 32.0
			var a = clamp(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	img.unlock()
	var tex = ImageTexture.new()
	tex.create_from_image(img)
	return tex


func _process(delta: float) -> void:
	if _fini:
		return
	_t += delta
	var flotte = Vector2(0, sin(_t * 2.2) * _taille * 0.03)

	if _t < T_EVEIL:
		# ÉVEIL : le fond s'assombrit, la hache flotte, ses yeux s'allument
		var k = _t / T_EVEIL
		_voile.color.a = lerp(0.0, 0.85, min(1.0, k * 2.0))
		_avant.rect_position = _centre - _avant.rect_size / 2.0 + flotte
		_avant.modulate = Color(1, 1, 1).linear_interpolate(Color(1.4, 0.9, 0.9) if not _apaisee else Color(1.3, 1.2, 0.9), k)
	elif _t < T_SUSPENSION:
		# SURCHARGE : tremblement, éclairs, tourbillon qui se resserre
		var k = (_t - T_EVEIL) / (T_SUSPENSION - T_EVEIL)
		_tourbillon.emitting = true
		_tourbillon.emission_sphere_radius = lerp(_taille * 0.95, _taille * 0.35, k)
		var tremble = _taille * 0.04 * k * k
		_avant.rect_position = _centre - _avant.rect_size / 2.0 + flotte * (1.0 - k) + Vector2(rand_range(-tremble, tremble), rand_range(-tremble, tremble))
		var ecrase = 0.05 * k * sin(_t * 30.0)
		_avant.rect_scale = Vector2(1.0 + ecrase, 1.0 - ecrase)
		_avant.modulate = Color(1.4 + 0.6 * k, 0.9, 0.9) if not _apaisee else Color(1.3 + 0.4 * k, 1.2 + 0.3 * k, 0.9)
		if _t >= _prochain_eclair:
			_prochain_eclair = _t + lerp(0.18, 0.05, k)
			_nouveaux_eclairs(1 + int(k * 3.5))
	elif _t < T_RUPTURE:
		# L'ANTICIPATION : un instant figée, comprimée
		_tourbillon.emitting = false
		_convergence.emitting = false
		_eclairs = []
		_avant.rect_position = _centre - _avant.rect_size / 2.0
		_avant.rect_scale = Vector2(0.86, 1.12)
	elif not _rupture_faite:
		_rupture()

	if _rupture_faite:
		_revelation(delta)

	if _secousse > 0.0:
		_scene.rect_position = Vector2(rand_range(-_secousse, _secousse), rand_range(-_secousse, _secousse))
		_secousse = max(0.0, _secousse - delta * 40.0)
	else:
		_scene.rect_position = Vector2.ZERO

	if _t >= T_FIN - DUREE_EFFACEMENT:
		modulate.a = clamp((T_FIN - _t) / DUREE_EFFACEMENT, 0.0, 1.0)
	if _t >= T_FIN:
		_terminer()
	_fond.update()
	_dessin.update()


# RUPTURE : l'ancienne hache disparaît dans un anneau de flammes
func _rupture() -> void:
	_rupture_faite = true
	_eclairs = []
	_avant.visible = false
	_flash.color = Color(_c1.r, _c1.g, _c1.b, 0.45)
	_flammes.emitting = true
	_explosion.emitting = true
	_secousse = _taille * 0.1
	# La silhouette apparaît au cœur des flammes
	_jouer_coup(0)


# RÉVÉLATION : la silhouette, puis un palier par coup du « duun »
func _revelation(delta: float) -> void:
	_flash.color.a = max(0.0, _flash.color.a - delta * 2.5)
	if not _son_joue and _t >= T_SON_REVELATION:
		_son_joue = true
		SoundManager.play(SON_REVELATION, 0, 0, true)
	while _coup < 4 and _t >= T_COUPS[_coup - 1]:
		_jouer_coup(_coup)
	# Le « pop » : un peu plus grande au moment du coup, puis elle se pose
	var k = clamp((_t - _t_coup) / DUREE_POP, 0.0, 1.0)
	var taille = ETATS_TAILLE[_coup - 1] * (1.0 + POP * (1.0 - k))
	_apres.rect_scale = Vector2.ONE * taille
	_apres.rect_rotation = ETATS_ANGLE[_coup - 1]
	_apres.rect_position = _centre - _apres.rect_size / 2.0 + Vector2(0, sin(_t * 2.2) * _taille * 0.02)


# Montre l'état n (0 = silhouette, 1 à 3 = les coups du « duun »)
func _jouer_coup(n: int) -> void:
	_coup = n + 1
	_t_coup = _t
	_apres.visible = true
	if _coup == 1:
		_apres.modulate = Color(0, 0, 0, 1)
		return
	_apres.modulate = Color(1, 1, 1, 1)
	# Chaque coup frappe un peu plus fort que le précédent
	_flash.color = Color(_c1.r, _c1.g, _c1.b, 0.15 + 0.1 * _coup)
	_secousse = _taille * 0.02 * _coup
	if _coup == 4:
		_braises.emitting = true


# Des éclairs qui viennent de l'extérieur et frappent la hache, avec des
# branches. Couleur au hasard : rouge OU mauve (elle est maudite)
func _nouveaux_eclairs(nombre: int) -> void:
	_eclairs = []
	for i in nombre:
		var angle = rand_range(0.0, TAU)
		var depart = Vector2(cos(angle), sin(angle)) * _taille * rand_range(1.0, 1.5)
		var a2 = angle + rand_range(-0.3, 0.3)
		var arrivee = Vector2(cos(a2), sin(a2)) * _taille * 0.18
		var pts = _zigzag(depart, arrivee, 9, _taille * 0.09)
		var branches = []
		for b in 2:
			var p: Vector2 = pts[2 + randi() % 5]
			var ab = p.angle() + rand_range(-1.2, 1.2)
			branches.append(_zigzag(p, p + Vector2(cos(ab), sin(ab)) * _taille * 0.3, 4, _taille * 0.05))
		_eclairs.append({"pts": pts, "branches": branches, "couleur": _c1 if randf() < 0.5 else _c2})


# Une ligne brisée de A à B : n morceaux, qui s'écartent au hasard de la
# ligne droite (plus au milieu qu'aux bouts)
func _zigzag(a: Vector2, b: Vector2, n: int, ecart: float) -> PoolVector2Array:
	var pts = PoolVector2Array()
	var cote = (b - a).normalized().tangent()
	pts.append(a)
	for i in range(1, n):
		var k = float(i) / n
		pts.append(a.linear_interpolate(b, k) + cote * rand_range(-ecart, ecart) * sin(k * PI))
	pts.append(b)
	return pts


# Appelée par les nœuds Dessin (coordonnées : centre de la scène = 0, 0)
func _dessiner(d: Node2D, devant: bool) -> void:
	if not devant:
		# Halo derrière la hache : il grandit pendant la charge, pulse à la fin
		var charge = clamp(_t / T_SUSPENSION, 0.0, 1.0) if not _rupture_faite else 0.0
		if _coup >= 4:
			charge = 0.5 + 0.2 * sin(_t * 5.0)
		if charge > 0.0:
			for i in 4:
				var r = _taille * (0.35 + 0.12 * i) * (0.8 + charge * 0.6)
				d.draw_circle(Vector2.ZERO, r, Color(_c1.r, _c1.g, _c1.b, 0.07 * charge))
		return
	# Éclairs : 3 couches (halo large et transparent, trait coloré, cœur
	# blanc), qui vacillent (une fois sur 4, plus pâles)
	for e in _eclairs:
		var c: Color = e.couleur
		var vacille = 0.4 if randf() < 0.25 else 1.0
		var lignes = [e.pts] + e.branches
		for j in lignes.size():
			var m = 1.0 if j == 0 else 0.6
			d.draw_polyline(lignes[j], Color(c.r, c.g, c.b, 0.18 * vacille), 12.0 * m)
			d.draw_polyline(lignes[j], Color(c.r, c.g, c.b, 0.85 * vacille).lightened(0.15), 4.0 * m)
			d.draw_polyline(lignes[j], Color(1, 0.93, 0.93, 0.95 * vacille), 1.5 * m)


# Les boutons « d'interface » du jeu. En coop, le jeu duplique chaque action
# par manette : « ui_accept_0 », « ui_accept_1 »... (c'est ce que fait sa
# fonction Utils.is_player_action_pressed, et son FocusEmulator)
const ACTIONS_PASSER = ["ui_accept", "ui_select", "ui_cancel", "ui_info", "ui_ban"]


# Une touche, un clic, un bouton : on saute directement à la révélation
func _input(event: InputEvent) -> void:
	if _fini or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	if RunData.is_coop_run and not _est_a_moi(event):
		return
	get_tree().set_input_as_handled()
	if _t < T_FIN - DUREE_EFFACEMENT:
		_lecteur_montee.stop()
		if not _rupture_faite:
			_rupture()
		_t = T_FIN - DUREE_EFFACEMENT
		while _coup < 4:
			_jouer_coup(_coup)
		_t_coup = _t - DUREE_POP
		_eclairs = []


# En coop : cette entrée vient-elle du joueur de cette cinématique ?
# - un bouton/une touche : on teste ses actions à lui (sa manette ou son clavier)
# - un clic : la souris appartient au joueur qui joue au clavier
func _est_a_moi(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return not Utils.is_player_using_gamepad(player_index)
	for action in ACTIONS_PASSER:
		if Utils.is_player_action_pressed(event, player_index, action):
			return true
	return false


func _terminer() -> void:
	_fini = true
	emit_signal("finie")
	queue_free()
