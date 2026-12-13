extends "res://visual_effects/fog_viewport.gd"

# =============================================================================
#  Extension de script (ModLoader) de res://visual_effects/fog_viewport.gd
#
#  Comment le jeu fait le brouillard : une image noire couvre l'écran, et sous
#  chaque joueur on dessine un « trou » de lumière (un cercle blanc,
#  player_light_in_shadow.png). Ce script dessine ces trous dans une image à
#  part (un Viewport), qui sert ensuite de masque au brouillard.
#
#  On ajoute un deuxième trou, en forme de cône, devant chaque joueur qui
#  porte un effet « Cône de lumière » (voir content/effects/effet_cone_lumiere.gd).
#  Le cône tourne vers la direction où la patate se déplace, et garde la
#  dernière direction quand elle s'arrête.
#
#  Le brouillard « permanent » de l'Homme des cavernes passe par le même
#  script : le cône marche donc aussi pour lui, à chaque vague.
# =============================================================================

const VACDLT_CONE_ID = "vacdlt_cone_lumiere"
const VACDLT_TAILLE_TEXTURE = 256        # côté de l'image du cône, en pixels
# Rayon du DERNIER anneau de lumière du jeu : ~238 px dans son image
# (player_light_in_shadow.png), et sa scène l'agrandit en permanence à x1,5
# (AnimationPlayer2) → ~357 px. Donc Value = 100 → le faisceau s'arrête
# pile sur le dernier anneau ; 150 → une fois et demie plus loin.
const VACDLT_RAYON_CERCLE_JEU = 357.0
const VACDLT_VITESSE_ROTATION = 10.0     # plus c'est grand, plus le cône suit vite

var _vacdlt_cones: Array = []        # un Sprite par joueur (null s'il n'a pas de lampe)
var _vacdlt_longueurs: Array = []    # longueur du cône, en % du rayon de vision
var _vacdlt_directions: Array = []   # dernier angle de déplacement connu


func _initialize():
	._initialize()
	# Le script d'origine se détruit lui-même quand la vague n'a pas de brouillard
	if is_queued_for_deletion() or not is_instance_valid(main) or not main._is_fog_wave:
		return

	for i in RunData.get_player_count():
		var reglage = _vacdlt_reglage_cone(i)
		_vacdlt_longueurs.append(reglage[0])
		_vacdlt_directions.append(0.0)
		if reglage[0] <= 0:
			_vacdlt_cones.append(null)
			continue
		var cone = Sprite.new()
		cone.texture = _vacdlt_texture_cone(_vacdlt_angle_avec_visibilite(reglage[1], i))
		cone.centered = false
		# Le point de pivot (la pointe du cône) est au milieu du bord gauche :
		# c'est là que se trouve la patate.
		cone.offset = Vector2(0, -VACDLT_TAILLE_TEXTURE / 2.0)
		# Même « peinture » que le cercle du jeu (shader qui fait onduler la lumière)
		if player_lights.size() > i and player_lights[i] != null:
			var cercle = player_lights[i].get_node_or_null("player_light_in_shadow")
			if cercle != null:
				cone.material = cercle.material
		add_child(cone)
		_vacdlt_cones.append(cone)


func _process(delta):
	if _vacdlt_cones.empty():
		return

	for i in _vacdlt_cones.size():
		var cone = _vacdlt_cones[i]
		if cone == null:
			continue
		# Joueur mort : le jeu retire son cercle, on retire le cône
		if i >= player_lights.size() or player_lights[i] == null:
			cone.queue_free()
			_vacdlt_cones[i] = null
			continue

		var mouvement = main._players[i]._current_movement
		if mouvement.length() > 0.1:
			_vacdlt_directions[i] = mouvement.angle()
		cone.rotation = lerp_angle(cone.rotation, _vacdlt_directions[i], min(1.0, delta * VACDLT_VITESSE_ROTATION))

		# Même position que le cercle du jeu (déjà calculée par le script d'origine),
		# et une taille qui suit le bonus de visibilité et le zoom de la caméra.
		cone.global_position = player_lights[i].global_position
		var longueur_px = VACDLT_RAYON_CERCLE_JEU * _vacdlt_longueurs[i] / 100.0
		var bonus = 1.0 + (_player_bonus[i] if i < _player_bonus.size() else 0.0)
		cone.scale = Vector2.ONE * (longueur_px / VACDLT_TAILLE_TEXTURE) * bonus / camera.zoom.x


# Cherche la Lampe frontale (ou tout objet avec l'effet « Cône de lumière »)
# chez le joueur. Renvoie [longueur en %, angle en degrés], ou [0, 0] sans lampe.
func _vacdlt_reglage_cone(player_index: int) -> Array:
	for item in RunData.get_player_items(player_index):
		for effect in item.effects:
			if effect != null and effect.has_method("get_id") and effect.get_id() == VACDLT_CONE_ID:
				return [effect.value, effect.angle_degres]
	return [0, 0]


# L'angle du faisceau suit la visibilité, comme sa longueur :
# +50 % de visibilité → angle x1,5 ; -30 % → angle x0,7.
# _player_bonus vient du script d'origine (visibilité / 100), calculé une
# fois par vague. On borne entre 20° et 170° pour garder une forme de cône.
func _vacdlt_angle_avec_visibilite(angle_de_base: int, player_index: int) -> int:
	var bonus = _player_bonus[player_index] if player_index < _player_bonus.size() else 0.0
	return int(clamp(angle_de_base * (1.0 + bonus), 20, 170))


# Dessine l'image du faisceau par calcul, « à plats » comme le cercle du jeu :
# des calques emboîtés, chacun d'une couleur unie (pas de dégradé).
# Chaque calque = [longueur, largeur, lumière] :
#   - longueur : jusqu'où il va (1.0 = bout du faisceau)
#   - largeur  : quelle part de l'angle il couvre (1.0 = angle complet)
#   - lumière  : 0 = noir (brouillard), 1 = blanc (on voit tout)
# Le pixel prend la lumière du calque le plus clair qui le couvre.
# Du plus grand et sombre au plus petit et clair, comme des poupées russes.
const VACDLT_CALQUES = [
	[1.00, 1.00, 0.20],
	[0.92, 0.82, 0.40],
	[0.82, 0.62, 0.70],
	[0.70, 0.42, 1.00],
]

# Gardée en mémoire par angle, pour ne la dessiner qu'une fois par partie.
func _vacdlt_texture_cone(angle_degres: int) -> ImageTexture:
	var cle = "vacdlt_texture_paliers_%d" % angle_degres
	if Engine.has_meta(cle):
		return Engine.get_meta(cle)

	var taille = VACDLT_TAILLE_TEXTURE
	var demi_angle = deg2rad(angle_degres) / 2.0
	var image = Image.new()
	image.create(taille, taille, false, Image.FORMAT_RGB8)
	image.lock()
	for x in taille:
		for y in taille:
			var point = Vector2(x, y - taille / 2.0)
			var distance = point.length() / taille       # 0 à la pointe, 1 au bout
			var ecart = abs(point.angle()) / demi_angle  # 0 au centre, 1 sur le bord
			var lumiere = 0.0
			for calque in VACDLT_CALQUES:
				if distance <= calque[0] and ecart <= calque[1]:
					lumiere = max(lumiere, calque[2])
			image.set_pixel(x, y, Color(lumiere, lumiere, lumiere))
	image.unlock()

	var texture = ImageTexture.new()
	# 4 = FLAG_FILTER seul : lissage, mais pas de répétition de l'image
	# (sinon les ondulations du shader font « déborder » un bord sur l'autre)
	texture.create_from_image(image, 4)
	Engine.set_meta(cle, texture)
	return texture
