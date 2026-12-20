extends Node2D

# =============================================================================
#  LA DÉVORATION : la hache-démon aspire ce qu'elle tue.
#
#  Au lieu de la mort normale (l'ennemi tourne et rétrécit), un ennemi tué
#  par la hache-démon :
#    1. se DISSOUT : une copie de son image, avec le shader
#       ethbk_dissolution.shader, se troue par plaques au bord incandescent ;
#    2. lâche des ÉCLATS (sang et braises) qui jaillissent, puis sont
#       ASPIRÉS par la hache-démon, qu'ils suivent même si elle bouge ;
#    3. la hache-démon s'illumine un instant quand ils arrivent.
#
#  UN SEUL nœud pour toute la scène de combat (créé au premier kill, par
#  devorer()), qui gère tous les éclats dans un tableau et les dessine tous
#  dans un seul _draw() : beaucoup moins cher qu'un nœud par éclat.
#
#  BEAUCOUP DE KILLS D'UN COUP : on se fixe des limites.
#  - MAX_DISSOLUTIONS ennemis peuvent se dissoudre en même temps ; au-delà,
#    l'ennemi a la mort normale du jeu (il lâche quand même des éclats).
#  - Les éclats : plus il y en a déjà, moins on en crée par ennemi, mais plus
#    gros (des « amalgames ») : jamais plus de MAX_ECLATS au total.
#
#  L'ennemi original : on cache seulement son image (Sprite) ; on la
#  ré-affiche REAFFICHER s plus tard. À ce moment, l'animation de mort du jeu
#  l'a déjà réduite à presque rien, et l'ennemi n'est pas encore rangé dans
#  la réserve (le jeu le réutilise à 1 s) : il ne réapparaîtra pas caché.
#
#  Stade 5 (hache apaisée) : les éclats et l'éclair de la hache sont dorés,
#  comme des âmes libérées.
# =============================================================================

const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const SHADER = preload("res://mods-unpacked/Ethinil-Berserker/content/devoration/ethbk_dissolution.shader")
const NOM = "EthbkDevoration"

const DUREE_DISSOLUTION = 0.55
const REAFFICHER = 0.6
const MAX_DISSOLUTIONS = 40
const MAX_ECLATS = 600
# Éclats par ennemi quand il y en a peu (le nombre baisse s'il y en a beaucoup)
const ECLATS_PAR_ENNEMI = 12
# Le jaillissement dure GERBE s, puis ils sont aspirés
const GERBE = 0.22
const VIE_MAX = 1.8

const SANG = [Color(0.75, 0.02, 0.06), Color(0.5, 0.0, 0.03), Color(1.0, 0.4, 0.1)]
const OR = [Color(1.0, 0.85, 0.4), Color(1.0, 1.0, 0.85), Color(1.0, 0.65, 0.2)]

var _dissolutions = []   # {sprite, materiau, age}
var _eclats = []         # {pos, vit, age, cible (weakref de l'arme), couleur, taille}
var _lueurs = {}         # arme (weakref) -> intensité, pour l'éclat de la hache


# Appelée par la hache-démon pour chaque ennemi qu'elle tue
static func devorer(arme, ennemi) -> void:
	if not is_instance_valid(ennemi) or not is_instance_valid(arme) or not arme.is_inside_tree():
		return
	var scene = arme.get_tree().current_scene
	if scene == null:
		return
	var noeud = scene.get_node_or_null(NOM)
	if noeud == null:
		noeud = load("res://mods-unpacked/Ethinil-Berserker/content/devoration/ethbk_devoration.gd").new()
		noeud.name = NOM
		scene.add_child(noeud)
	noeud.ajouter(arme, ennemi)


func ajouter(arme, ennemi) -> void:
	if not ("sprite" in ennemi):
		return
	var image: Sprite = ennemi.sprite
	if image == null or image.texture == null:
		return
	var palette = OR if ETHBK_EVOLUTION.etat(arme.player_index).dernier else SANG
	var cadre: Rect2 = image.get_rect()
	var monde: Transform2D = image.global_transform

	# 1. La dissolution
	if _dissolutions.size() < MAX_DISSOLUTIONS:
		var copie = Sprite.new()
		copie.texture = image.texture
		copie.centered = image.centered
		copie.offset = image.offset
		copie.flip_h = image.flip_h
		copie.flip_v = image.flip_v
		copie.hframes = image.hframes
		copie.vframes = image.vframes
		copie.frame = image.frame
		copie.region_enabled = image.region_enabled
		copie.region_rect = image.region_rect
		var materiau = ShaderMaterial.new()
		materiau.shader = SHADER
		materiau.set_shader_param("couleur_bord", palette[2])
		copie.material = materiau
		add_child(copie)
		copie.global_transform = monde
		_dissolutions.append({"sprite": copie, "materiau": materiau, "age": 0.0})
		image.visible = false
		var _e = get_tree().create_timer(REAFFICHER, false).connect("timeout", self, "_reafficher", [weakref(image)])

	# 2. Les éclats : moins nombreux mais plus gros quand il y en a beaucoup
	var place = MAX_ECLATS - _eclats.size()
	if place <= 0:
		return
	var nombre = ECLATS_PAR_ENNEMI
	var grossir = 1.0
	if _eclats.size() > MAX_ECLATS / 2:
		nombre = 4
		grossir = 1.8
	elif _eclats.size() > MAX_ECLATS / 4:
		nombre = 7
		grossir = 1.35
	nombre = int(min(nombre, place))
	var centre = monde.xform(cadre.position + cadre.size / 2.0)
	var cible = weakref(arme)
	for i in nombre:
		var p = cadre.position + Vector2(randf() * cadre.size.x, randf() * cadre.size.y)
		var pos = monde.xform(p)
		var dehors = (pos - centre).normalized() if pos != centre else Vector2.UP
		_eclats.append({
			"pos": pos,
			# Jaillissement : vers l'extérieur et un peu vers le haut
			"vit": (dehors + Vector2(0, -0.6)).normalized() * rand_range(80.0, 200.0),
			"age": -randf() * 0.08,
			"cible": cible,
			"couleur": palette[randi() % palette.size()],
			"taille": rand_range(2.0, 4.0) * grossir,
		})


func _reafficher(ref) -> void:
	var image = ref.get_ref()
	if image != null:
		image.visible = true


func _process(delta: float) -> void:
	# Dissolutions
	var encore = []
	for d in _dissolutions:
		d.age += delta
		if not is_instance_valid(d.sprite):
			continue
		var k = d.age / DUREE_DISSOLUTION
		if k >= 1.0:
			d.sprite.queue_free()
			continue
		d.materiau.set_shader_param("progres", k)
		encore.append(d)
	_dissolutions = encore

	# Éclats
	var restants = []
	for e in _eclats:
		e.age += delta
		if e.age < 0.0:
			restants.append(e)
			continue
		var arme = e.cible.get_ref()
		if e.age < GERBE or arme == null or not is_instance_valid(arme):
			# La gerbe (ou plus de hache : ils retombent et s'éteignent)
			e.vit *= 0.9
			e.vit.y += 120.0 * delta
		else:
			# Aspirés : de plus en plus vite vers la tête de la hache
			var but: Vector2 = arme._hitbox.global_position
			var vers = but - e.pos
			var distance = vers.length()
			if distance < 14.0:
				_illuminer(e.cible)
				continue
			var vitesse = 250.0 + 900.0 * clamp((e.age - GERBE) / 0.6, 0.0, 1.0)
			e.vit = e.vit.linear_interpolate(vers / distance * vitesse, 0.2)
		e.pos += e.vit * delta
		if e.age < VIE_MAX:
			restants.append(e)
	_eclats = restants

	# La lueur des haches s'éteint doucement
	for ref in _lueurs.keys():
		var arme = ref.get_ref()
		_lueurs[ref] = max(0.0, _lueurs[ref] - delta * 3.0)
		if arme != null and is_instance_valid(arme):
			var l = _lueurs[ref]
			# Stade 5 (apaisée) : éclair doré ; avant : éclair rouge-orangé
			if ETHBK_EVOLUTION.etat(arme.player_index).dernier:
				arme.sprite.self_modulate = Color(1.0 + l, 1.0 + l * 0.85, 1.0 + l * 0.35)
			else:
				arme.sprite.self_modulate = Color(1.0 + l, 1.0 + l * 0.4, 1.0 + l * 0.3)
		if _lueurs[ref] <= 0.0:
			_lueurs.erase(ref)
	update()


# Un éclat arrive : la hache s'illumine un peu plus
func _illuminer(ref) -> void:
	for cle in _lueurs.keys():
		if cle.get_ref() == ref.get_ref():
			_lueurs[cle] = min(1.2, _lueurs[cle] + 0.08)
			return
	_lueurs[ref] = 0.08


func _draw() -> void:
	for e in _eclats:
		if e.age < 0.0:
			continue
		var c: Color = e.couleur
		var s: float = e.taille
		# Un halo léger, puis le cœur (petits carrés : le style du jeu)
		draw_circle(e.pos, s * 1.6, Color(c.r, c.g, c.b, 0.25))
		draw_rect(Rect2(e.pos - Vector2(s, s) / 2.0, Vector2(s, s)), c)
