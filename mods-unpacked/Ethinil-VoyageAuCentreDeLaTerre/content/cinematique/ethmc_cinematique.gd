extends Control

# =============================================================================
#  CINÉMATIQUE D'ASSEMBLAGE d'un MK (version 2 : le pilote au travail).
#
#  Lancée par la boutique quand le joueur clique « Assembler le MK2 » dans
#  la fenêtre du mecha. Tout est construit en code et suit une LIGNE DE
#  TEMPS (la variable _t, en secondes) dans _process :
#
#    0,0 → 0,5   le fond s'assombrit, le MK apparaît en SILHOUETTE
#    0,6 → …     le TRAVAIL : le pilote enchaîne ses actions (marteau, clé,
#                pince, tournevis, soudure), une à gauche, une à droite du
#                MK. Pendant ce temps, la ligne jaune monte (shader
#                ethmc_cine_revele.shader) et le MK se répare de bas en haut.
#                Le TEMPS PASSE : l'horloge défile (18:00 -> 06:00) et le
#                ciel passe du soir à la nuit puis à l'aube.
#    fin         flash blanc, RÉVÉLATION (le stade change VRAIMENT ici :
#                STADES.assembler), « MK2 ! » et le nom de l'arme, fondu.
#
#  Plus le MK est haut, plus il y a d'actions (MK1 : 3, MK2 : 4, MK3-4 : 5).
#  Un clic / A / Échap passe : avant la révélation, on saute à la
#  révélation (le stade est toujours assemblé) ; après, on termine.
#
#  ZONE : la cinématique remplit son PARENT (toute la boutique en solo, la
#  COLONNE du joueur en coop). Tout est dessiné dans un « cadre » à la
#  taille de référence (1000 × 1080 au moins), réduit (rect_scale) si la
#  zone est plus petite. Rien ne déborde chez le voisin (rect_clip_content).
#  ENTRÉES : seulement celles de SON joueur. Un bouton invisible
#  (_attrape) prend le focus de ce joueur : son A passe la cinématique au
#  lieu d'acheter l'objet caché dessous ; B / Échap aussi (_input).
#
#  Unity : l'équivalent d'une Timeline / coroutine, écrite à la main avec un
#  chronomètre. Godot a aussi l'AnimationPlayer, mais ici tout est calculé
#  (positions, nombre d'actions selon le MK) : le code est plus simple.
# =============================================================================

signal terminee(player_index)

const STADES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")
const DOSSIER = "res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/cinematique/"
const IMAGES = DOSSIER + "ethmc_cine_mk%d.png"
const SHADER_REVELE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/cinematique/ethmc_cine_revele.shader")
const NOMS_ARMES = ["", "WEAPON_ETHMC_EMBER", "WEAPON_ETHMC_BLAZE", "WEAPON_ETHMC_SCORCH", "WEAPON_ETHMC_INFERNO"]
const POLICE_TITRE = preload("res://resources/fonts/actual/base/font_100_outline.tres")
const POLICE_ARME = preload("res://resources/fonts/actual/base/font_40_outline.tres")
const POLICE_AIDE = preload("res://resources/fonts/actual/base/font_26_outline.tres")
const SON_COUP = preload("res://items/consumables/meca_parts/mechanize_weapon.wav")
const SON_REVELATION = preload("res://items/consumables/meca_parts/dismantle_weapon.wav")
# Le gros « BOUM » de la révélation : une explosion du jeu (celle des roquettes)
const SON_IMPACT = preload("res://projectiles/rocket/explosion_small_short_01.wav")
# Le RISER (son qui monte en tension) : ton fichier, coupé à son sommet
# (7,0 s). On le cale pour que ce sommet tombe PILE sur la révélation.
const SON_RISER = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/cinematique/ethmc_son_riser.ogg")
const RISER_SOMMET = 7.0
const JAUNE = Color(1, 0.8, 0.15)

# Où le dessin commence / finit dans chaque image de MK (pour la ligne)
const HAUT_DESSIN = [0.0, 0.02, 0.02, 0.02, 0.065]
const BAS_DESSIN = [0.0, 0.98, 0.98, 0.98, 0.875]

# --- Les 5 ACTIONS du pilote (images ethmc_action_N.png) ---
# bout : où frappe l'outil, en fraction de l'image (pour les étincelles)
# ecart : temps entre deux coups ; couleurs : étincelles (début, fin)
# son : fichier dans content/cinematique (vide = le son du jeu à chaque coup)
# repete : true = le son est rejoué à CHAQUE coup (marteau, pince : sons
#          courts) ; false = joué une fois au début (sons longs ~1,5 s)
# volume : (facultatif) volume du son en dB, −2 si absent (+6 dB = onde 2 fois plus ample)
const ACTIONS = [
	{"nom": "marteau", "son": "ethmc_son_marteau.ogg", "repete": true, "bout": Vector2(0.72, 0.80), "ecart": 0.50, "couleurs": [Color(1, 0.95, 0.6), Color(1, 0.55, 0.1, 0)]},
	{"nom": "cle", "son": "ethmc_son_cle.ogg", "repete": false,       "bout": Vector2(0.80, 0.78), "ecart": 0.40, "couleurs": [Color(1, 1, 0.8), Color(0.9, 0.7, 0.3, 0)]},
	{"nom": "pince", "son": "ethmc_son_pince.ogg", "repete": true,     "bout": Vector2(0.74, 0.70), "ecart": 0.45, "couleurs": [Color(1, 0.9, 0.5), Color(1, 0.5, 0.1, 0)]},
	{"nom": "tournevis", "son": "ethmc_son_tournevis.ogg", "repete": false, "volume": 6.0, "bout": Vector2(0.62, 0.85), "ecart": 0.33, "couleurs": [Color(1, 1, 0.8), Color(0.8, 0.8, 0.6, 0)]},
	{"nom": "soudure", "son": "ethmc_son_soudure.ogg", "repete": false,   "bout": Vector2(0.68, 0.87), "ecart": 0.07, "couleurs": [Color(0.75, 0.9, 1.0), Color(1, 0.5, 0.1, 0)]},
]
# Quelles actions selon leur nombre (on garde toujours la soudure pour finir)
const ORDRE = {3: [0, 2, 4], 4: [0, 1, 3, 4], 5: [0, 1, 2, 3, 4]}
# Où se met le pilote pour chaque action jouée (en alternance gauche/droite).
# x : -1 = à gauche du MK, 1 = à droite (image retournée en miroir) ;
# y : hauteur des pieds du pilote, en fraction du MK (0 = haut, 1 = pieds)
const PLACES = [Vector2(-1, 0.95), Vector2(1, 0.65), Vector2(-1, 0.55), Vector2(1, 0.95), Vector2(-1, 0.35)]

const TAILLE_MK = 480.0
const TAILLE_PILOTE = 210.0
# Durée d'une action, par MK (index = MK) : le MK4 prend son temps
const DUREES_ACTION = [0.0, 1.5, 1.5, 1.6, 1.8]
# INTENSITÉ par MK (0 = calme, 1 = le plus violent). Elle règle : le zoom
# de la caméra, la longueur du flash, la secousse, l'explosion d'étincelles
# de la révélation, la taille du titre au départ, le nombre d'étincelles…
const FORCE = [0.0, 0.25, 0.5, 0.75, 1.0]
const SECOUSSE = 7.0

# Le temps qui passe : ciel (soir -> nuit -> aube) et horloge
const CIEL = [Color(0.30, 0.13, 0.08), Color(0.03, 0.04, 0.12), Color(0.28, 0.20, 0.14)]
const HEURE_DEBUT = 18.0
const HEURES_DE_TRAVAIL = 12.0

var player_index: int = 0
var stade_cible: int = 1
var _force: = 0.0              # FORCE[stade_cible]
var _duree: = 1.5              # DUREES_ACTION[stade_cible]

var _t: = 0.0
var _secousse: = 0.0
var _revele: = false
var _actions: = []            # index dans ACTIONS, dans l'ordre joué
var _action_courante: = -1
var _prochain_coup: = 0.0

# Ligne de temps (calculée selon le nombre d'actions, dans lancer)
var T_APPARITION: = 0.5
var T_DEBUT_TRAVAIL: = 0.6
var T_FIN_TRAVAIL: = 0.0
var T_REVELATION: = 0.0
var T_TITRES: = 0.0
var T_DISPARITION: = 0.0
var T_FIN: = 0.0

var _fond: ColorRect
var _scene: Control           # tout ce qui secoue
var _mecha: TextureRect
var _materiau: ShaderMaterial
var _pilote: TextureRect
var _flash: ColorRect
var _horloge: Label
var _titre: Label
var _arme: Label
var _aide: Label
var _riser: AudioStreamPlayer
var _cadre: Control            # tout le dessin, réduit pour tenir dans la zone
var _attrape: TextureButton    # bouton invisible : clic / A = passer
var _taille: = Vector2(1920, 1080)   # taille du cadre (avant réduction)

# Taille minimale de référence du dessin (le MK, le pilote de chaque côté,
# les titres dessous). Plus petit que ça, on réduit.
const TAILLE_REFERENCE = Vector2(1000, 1080)


# Aperçu (scène de test) : on joue la cinématique d'un MK choisi sans
# toucher à la partie (pas de RunData, pas d'assemblage réel)
var apercu: = false


func lancer_apercu(p_stade_cible: int) -> void:
	apercu = true
	_demarrer(int(clamp(p_stade_cible, 1, 4)))
	_attrape.call_deferred("grab_focus")


func lancer(p_player_index: int) -> void:
	player_index = p_player_index
	_demarrer(STADES.stade(player_index) + 1)
	# Le focus de CE joueur va sur notre bouton invisible (vrai focus en
	# solo, émulateur du joueur en coop)
	Utils.focus_player_control(_attrape, player_index)


func _demarrer(p_stade_cible: int) -> void:
	stade_cible = p_stade_cible
	_force = FORCE[stade_cible]
	_duree = DUREES_ACTION[stade_cible]
	var n = int(clamp(stade_cible + 2, 3, 5))
	_actions = ORDRE[n]
	T_FIN_TRAVAIL = T_DEBUT_TRAVAIL + n * _duree
	T_REVELATION = T_FIN_TRAVAIL + 0.3 + 0.3 * _force   # le flash monte plus longtemps
	T_TITRES = T_REVELATION + 0.35
	T_DISPARITION = T_TITRES + 1.8 + 0.7 * _force        # on admire plus longtemps
	T_FIN = T_DISPARITION + 0.4
	_construire()


func _construire() -> void:
	set_anchors_and_margins_preset(PRESET_WIDE)
	mouse_filter = MOUSE_FILTER_STOP   # bloque les clics vers la boutique
	rect_clip_content = true           # rien ne dépasse de la zone

	_fond = ColorRect.new()
	_fond.color = Color(CIEL[0].r, CIEL[0].g, CIEL[0].b, 0)
	_fond.set_anchors_and_margins_preset(PRESET_WIDE)
	_fond.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fond)

	# Le CADRE : tout le dessin, à la taille de référence, réduit au besoin
	_cadre = Control.new()
	_cadre.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_cadre)

	_scene = Control.new()
	_scene.mouse_filter = MOUSE_FILTER_IGNORE
	_cadre.add_child(_scene)

	# Le MK, avec le shader qui le dévoile de bas en haut
	_mecha = TextureRect.new()
	_mecha.texture = load(IMAGES % stade_cible)
	_mecha.rect_size = Vector2(TAILLE_MK, TAILLE_MK)
	_mecha.rect_pivot_offset = Vector2(TAILLE_MK / 2.0, TAILLE_MK)   # rebond depuis les pieds
	_mecha.modulate.a = 0.0
	_mecha.mouse_filter = MOUSE_FILTER_IGNORE
	_materiau = ShaderMaterial.new()
	_materiau.shader = SHADER_REVELE
	_materiau.set_shader_param("haut_dessin", HAUT_DESSIN[stade_cible])
	_materiau.set_shader_param("bas_dessin", BAS_DESSIN[stade_cible])
	_materiau.set_shader_param("progression", 0.0)
	_mecha.material = _materiau
	_scene.add_child(_mecha)

	# Le pilote (son image change à chaque action), DEVANT le MK
	_pilote = TextureRect.new()
	_pilote.expand = true
	_pilote.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pilote.rect_size = Vector2(TAILLE_PILOTE, TAILLE_PILOTE)
	_pilote.rect_pivot_offset = Vector2(TAILLE_PILOTE / 2.0, TAILLE_PILOTE)
	_pilote.modulate.a = 0.0
	_pilote.mouse_filter = MOUSE_FILTER_IGNORE
	_scene.add_child(_pilote)

	# L'horloge et l'aide sont posées sur la cinématique elle-même, PAS dans
	# _scene : elles ne zooment pas et ne tremblent pas avec la caméra
	_horloge = _nouveau_label(POLICE_ARME, Color(1, 1, 1, 0.85), "18:00", _cadre)
	_titre = _nouveau_label(POLICE_TITRE, JAUNE, "MK%d !" % stade_cible)
	_arme = _nouveau_label(POLICE_ARME, Color.white, tr(NOMS_ARMES[stade_cible]))
	_aide = _nouveau_label(POLICE_AIDE, Color(1, 1, 1, 0.5), tr("ETHMC_CINE_PASSER"), _cadre)

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_margins_preset(PRESET_WIDE)
	_flash.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_flash)

	# Le riser a SON PROPRE lecteur (pas SoundManager) : on doit pouvoir le
	# démarrer au milieu du fichier et l'arrêter si le joueur passe.
	# Bus « Sound » = le même que les bruitages : il suit le volume du jeu.
	_riser = AudioStreamPlayer.new()
	_riser.stream = SON_RISER
	if "loop" in SON_RISER:
		SON_RISER.loop = false
	_riser.bus = "Sound"
	_riser.volume_db = -3.0
	add_child(_riser)

	# Le bouton INVISIBLE qui couvre tout : clic (souris) ou A (manette du
	# joueur, y compris en coop via l'émulateur) = « pressed » = passer.
	# Un TextureButton sans image ne dessine rien.
	_attrape = TextureButton.new()
	_attrape.set_anchors_and_margins_preset(PRESET_WIDE)
	_attrape.focus_mode = FOCUS_ALL
	add_child(_attrape)
	var _e = _attrape.connect("pressed", self, "_passer")

	# Mise en place quand la zone a sa taille (et si elle change)
	_e = connect("resized", self, "_placer")
	call_deferred("_placer")


func _nouveau_label(police: Font, couleur: Color, texte: String, parent: Node = null) -> Label:
	var l = Label.new()
	l.add_font_override("font", police)
	l.add_color_override("font_color", couleur)
	l.text = texte
	l.align = Label.ALIGN_CENTER
	l.modulate.a = 0.0
	l.mouse_filter = MOUSE_FILTER_IGNORE
	(parent if parent != null else _scene).add_child(l)
	return l


func _placer() -> void:
	# La zone (boutique entière en solo, colonne en coop) ; on dessine dans
	# un cadre au moins aussi grand que la référence, réduit par k
	var zone = rect_size
	if zone.x < 1.0 or zone.y < 1.0:
		zone = get_viewport_rect().size
	var k = min(1.0, min(zone.x / TAILLE_REFERENCE.x, zone.y / TAILLE_REFERENCE.y))
	_taille = zone / k
	_cadre.rect_size = _taille
	_cadre.rect_scale = Vector2(k, k)
	_cadre.rect_position = Vector2.ZERO
	_scene.rect_size = _taille
	var ecran = _taille
	_mecha.rect_position = Vector2(ecran.x / 2.0 - TAILLE_MK / 2.0, ecran.y / 2.0 - 330)
	for l in [_horloge, _titre, _arme, _aide]:
		l.rect_size = Vector2(ecran.x, 0)
		l.rect_position.x = 0
	_horloge.rect_position.y = 40
	_titre.rect_position.y = ecran.y / 2.0 + 160
	_arme.rect_position.y = ecran.y / 2.0 + 280
	_aide.rect_position.y = ecran.y - 60
	_aide.modulate.a = 1.0
	# Pivots : la CAMÉRA zoome vers le centre du MK ; le titre grossit
	# depuis son propre centre
	_scene.rect_pivot_offset = _mecha.rect_position + Vector2(TAILLE_MK, TAILLE_MK) / 2.0
	_titre.rect_pivot_offset = Vector2(ecran.x / 2.0, _titre.get_minimum_size().y / 2.0)


func _process(delta: float) -> void:
	_t += delta
	var travail = clamp((_t - T_DEBUT_TRAVAIL) / (T_FIN_TRAVAIL - T_DEBUT_TRAVAIL), 0.0, 1.0)

	# Le fond, et le ciel qui passe du soir à la nuit puis à l'aube
	var ciel: Color
	if travail < 0.5:
		ciel = CIEL[0].linear_interpolate(CIEL[1], travail * 2.0)
	else:
		ciel = CIEL[1].linear_interpolate(CIEL[2], travail * 2.0 - 1.0)
	_fond.color = Color(ciel.r, ciel.g, ciel.b, clamp(_t / T_APPARITION, 0.0, 1.0) * 0.93)

	# L'horloge défile pendant le travail ; la ligne jaune monte
	if not _revele:
		_horloge.modulate.a = clamp((_t - T_DEBUT_TRAVAIL) / 0.3, 0.0, 1.0)
		var heures = fmod(HEURE_DEBUT + HEURES_DE_TRAVAIL * travail, 24.0)
		_horloge.text = "%02d:%02d" % [int(heures), int(fmod(heures * 60.0, 60.0))]
		_mecha.modulate.a = clamp(_t / T_APPARITION, 0.0, 1.0)
		_materiau.set_shader_param("progression", travail)
	else:
		_horloge.modulate.a = max(0.0, _horloge.modulate.a - delta * 3.0)

	_maj_pilote()

	# RISER : il démarre RISER_SOMMET secondes avant la révélation. Si la
	# cinématique est plus courte (MK1), on démarre directement au milieu
	# du fichier (from_position) : le sommet tombe quand même au bon moment
	var debut_riser = T_REVELATION - RISER_SOMMET
	if not _revele and not _riser.playing and _t >= debut_riser:
		_riser.play(max(0.0, _t - debut_riser))

	# Flash blanc avant la révélation, puis il retombe
	if _t >= T_FIN_TRAVAIL and _t < T_REVELATION:
		_flash.color.a = (_t - T_FIN_TRAVAIL) / (T_REVELATION - T_FIN_TRAVAIL)
	elif _t >= T_REVELATION:
		_flash.color.a = max(0.0, 1.0 - (_t - T_REVELATION) / (0.35 + 0.6 * _force))

	if _t >= T_REVELATION and not _revele:
		_reveler()

	# Petit rebond du MK révélé
	if _revele:
		var r = clamp((_t - T_REVELATION) / 0.4, 0.0, 1.0)
		var echelle = 1.0 + 0.08 * sin(r * PI) - 0.15 * (1.0 - r) * (1.0 - r)
		_mecha.rect_scale = Vector2(echelle, echelle)

	# CAMÉRA : zoom lent vers le MK pendant le travail, puis RECUL d'un coup
	# à la révélation (on dépasse un peu en arrière, puis on revient à 1)
	var zoom: float
	if not _revele:
		zoom = 1.0 + (0.12 + 0.10 * _force) * smoothstep(0.0, 1.0, travail)
	else:
		var r_cam = clamp((_t - T_REVELATION) / 0.6, 0.0, 1.0)
		zoom = 1.0 - (0.06 + 0.06 * _force) * (1.0 - r_cam) * (1.0 - r_cam)
	_scene.rect_scale = Vector2(zoom, zoom)

	# TITRE « MK3 ! » : arrive énorme et retombe à sa taille en REBONDISSANT
	var r_titre = clamp((_t - T_TITRES) / 0.5, 0.0, 1.0)
	var taille_titre = lerp(2.5 + _force, 1.0, _rebond(r_titre))
	_titre.rect_scale = Vector2(taille_titre, taille_titre)
	_titre.modulate.a = clamp((_t - T_TITRES) / 0.15, 0.0, 1.0)
	_arme.modulate.a = clamp((_t - T_TITRES - 0.3) / 0.4, 0.0, 1.0)

	_secousse = move_toward(_secousse, 0.0, delta * SECOUSSE * 5.0)
	_scene.rect_position = Vector2(rand_range(-1, 1), rand_range(-1, 1)) * _secousse

	if _t >= T_DISPARITION:
		modulate.a = 1.0 - clamp((_t - T_DISPARITION) / (T_FIN - T_DISPARITION), 0.0, 1.0)
	if _t >= T_FIN:
		_terminer()


# Courbe « ease out back » : va de 0 à 1 en DÉPASSANT un peu 1 avant d'y
# revenir (c'est ce qui donne l'effet de rebond)
func _rebond(x: float) -> float:
	var c1 = 1.70158
	var c3 = c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3) + c1 * pow(x - 1.0, 2)


# Le pilote : quelle action, où, et son animation (arrivée, coups, départ)
func _maj_pilote() -> void:
	if _revele or _t < T_DEBUT_TRAVAIL or _t >= T_FIN_TRAVAIL:
		_pilote.modulate.a = 0.0
		return
	var numero = int((_t - T_DEBUT_TRAVAIL) / _duree)
	var u = (_t - T_DEBUT_TRAVAIL) - numero * _duree   # temps dans l'action
	if numero != _action_courante:
		_commencer_action(numero)

	# Arrivée (petit saut) et départ (fondu) : on « coupe » d'une tâche à
	# l'autre, comme un montage accéléré
	var entree = clamp(u / 0.15, 0.0, 1.0)
	var sortie = clamp((_duree - u) / 0.2, 0.0, 1.0)
	_pilote.modulate.a = min(entree, sortie)
	var echelle = 0.85 + 0.15 * entree

	# Les coups : l'outil frappe, le pilote s'écrase un peu (squash)
	var action = ACTIONS[_actions[numero]]
	if u > 0.15 and u < _duree - 0.2 and _t >= _prochain_coup:
		_prochain_coup = _t + action.ecart
		_coup(action)
	var phase = clamp((_prochain_coup - _t) / max(action.ecart, 0.01), 0.0, 1.0)
	var ecrase = 0.06 * phase if action.ecart > 0.1 else 0.015 * sin(_t * 40.0)
	_pilote.rect_scale = Vector2(echelle * (1.0 + ecrase), echelle * (1.0 - ecrase))


func _commencer_action(numero: int) -> void:
	_action_courante = numero
	var k = _actions[numero]
	_pilote.texture = load(DOSSIER + "ethmc_action_%d.png" % (k + 1))
	var place = PLACES[numero % PLACES.size()]
	# À droite du MK : image retournée (le pilote travaille vers la gauche)
	_pilote.flip_h = place.x > 0
	var x = _mecha.rect_position.x + (-TAILLE_PILOTE * 0.55 if place.x < 0 else TAILLE_MK - TAILLE_PILOTE * 0.45)
	var y = _mecha.rect_position.y + TAILLE_MK * place.y - TAILLE_PILOTE
	_pilote.rect_position = Vector2(x, y)
	_prochain_coup = _t + 0.15
	if not ACTIONS[k].repete:
		_jouer_son(ACTIONS[k])


func _jouer_son(action: Dictionary) -> void:
	if action.son == "":
		SoundManager.play(SON_COUP, -8, 0.25, true)
		return
	var flux = load(DOSSIER + action.son)
	# Godot importe les .ogg EN BOUCLE par défaut : on coupe la boucle
	if "loop" in flux:
		flux.loop = false
	SoundManager.play(flux, action.get("volume", -2.0), 0.08, true)


# Un coup : étincelles au bout de l'outil, petite secousse, son
func _coup(action: Dictionary) -> void:
	var soudure = action.ecart < 0.1
	if not soudure:
		_secousse = SECOUSSE
	if action.repete or action.son == "":
		_jouer_son(action)
	var bout: Vector2 = action.bout
	if _pilote.flip_h:
		bout.x = 1.0 - bout.x
	var etincelles = CPUParticles2D.new()
	etincelles.one_shot = true
	etincelles.explosiveness = 1.0
	etincelles.amount = int((6 if soudure else 18) * (1.0 + _force))
	etincelles.lifetime = 0.35 if soudure else 0.5
	etincelles.direction = Vector2(0, -1)
	etincelles.spread = 120.0
	etincelles.gravity = Vector2(0, 700)
	etincelles.initial_velocity = 220.0
	etincelles.initial_velocity_random = 0.6
	etincelles.scale_amount = 3.0 if soudure else 4.0
	etincelles.scale_amount_random = 0.5
	var degrade = Gradient.new()
	degrade.colors = PoolColorArray(action.couleurs)
	etincelles.color_ramp = degrade
	etincelles.position = _pilote.rect_position + bout * _pilote.rect_size
	_scene.add_child(etincelles)
	etincelles.emitting = true
	get_tree().create_timer(1.0).connect("timeout", etincelles, "queue_free")


# La révélation : le stade change VRAIMENT ici
func _reveler() -> void:
	_revele = true
	_t = max(_t, T_REVELATION)
	_pilote.modulate.a = 0.0
	_mecha.material = null          # le MK entier, en couleurs
	_mecha.modulate = Color.white
	_riser.stop()                   # le BOUM prend le relais
	_secousse = SECOUSSE * (2.0 + 3.0 * _force)
	SoundManager.play(SON_IMPACT, 0, 0.0, true)
	SoundManager.play(SON_REVELATION, -2, 0.0, true)
	_explosion_etincelles()
	if not apercu:
		STADES.assembler(player_index)


# Gerbe d'étincelles qui part du centre du MK dans toutes les directions
func _explosion_etincelles() -> void:
	var gerbe = CPUParticles2D.new()
	gerbe.one_shot = true
	gerbe.explosiveness = 1.0
	gerbe.amount = int(40 + 80 * _force)
	gerbe.lifetime = 1.0
	gerbe.spread = 180.0
	gerbe.gravity = Vector2(0, 500)
	gerbe.initial_velocity = 450.0 + 350.0 * _force
	gerbe.initial_velocity_random = 0.7
	gerbe.scale_amount = 6.0
	gerbe.scale_amount_random = 0.6
	var degrade = Gradient.new()
	degrade.colors = PoolColorArray([Color(1, 1, 0.85), JAUNE, Color(1, 0.4, 0.05, 0)])
	degrade.offsets = PoolRealArray([0.0, 0.4, 1.0])
	gerbe.color_ramp = degrade
	gerbe.position = _mecha.rect_position + Vector2(TAILLE_MK, TAILLE_MK) / 2.0
	_scene.add_child(gerbe)
	gerbe.emitting = true
	get_tree().create_timer(1.5).connect("timeout", gerbe, "queue_free")


func _terminer() -> void:
	set_process(false)
	emit_signal("terminee", player_index)
	queue_free()


# Passer : clic ou A (le bouton invisible _attrape), ou B / Échap de CE
# joueur seulement (en coop, les autres joueurs continuent leurs achats)
func _input(event: InputEvent) -> void:
	if not Utils.is_player_cancel_pressed(event, player_index):
		return
	get_tree().set_input_as_handled()
	_passer()


func _passer() -> void:
	if _t < 0.3:
		return
	if not _revele:
		_t = T_REVELATION
		_reveler()
	elif _t < T_DISPARITION:
		_t = T_DISPARITION
