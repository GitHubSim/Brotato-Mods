extends Resource

# =============================================================================
#  Couche de cinématique (bibliothèque Transformations) : la BASE de la famille.
#
#  Le fond d'une cinématique est une PILE de couches (une seule ou autant
#  qu'on veut) : un voile coloré, un éventail d'images, des étoiles, une gerbe
#  d'étincelles… Chaque couche est un .tres réglable dans l'Inspecteur.
#
#  Ce script ne dessine rien : c'est le modèle. Un moddeur crée sa propre
#  couche en héritant :
#      extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"
#
#  Comme pour les déclencheurs, le .tres est PARTAGÉ : ce qui bouge pendant
#  la cinématique vit dans le NŒUD créé par creer(), pas dans la ressource.
#
#  « ctx » : infos fournies par le lecteur de cinématique :
#    lecteur (le nœud qui joue la cinématique), scene (la scène de combat),
#    joueurs (les nœuds Player transformés), centre (position du 1er joueur),
#    longue (bool : version longue ?), duree (secondes), bascule (0 à 1 :
#    le moment fort, où l'apparence change), potato_z (ordre d'affichage de
#    la patate), couleur_avant / couleur_apres (couleur du palier avant et
#    après la montée : voir couleur_de())
# =============================================================================

# Ordre d'affichage : plus grand = plus devant. La patate est à 100 pendant
# la cinématique (réglage « Potato Z » de la cinématique).
export(int) var z_index = 10


# Crée le nœud de la couche (le lecteur l'ajoute à la scène)
func creer(_ctx: Dictionary):
	var noeud = Node2D.new()
	noeud.z_index = z_index
	return noeud


# Appelé à chaque image. u = avancement de 0 (début) à 1 (fin),
# temps = secondes écoulées depuis le début.
func mettre_a_jour(_noeud, _u: float, _temps: float, _ctx: Dictionary) -> void:
	pass


# Appelé une seule fois, au moment de la bascule (le « BAM »)
func switch_point(_noeud, _ctx: Dictionary) -> void:
	pass


# Outil commun : 0 au début, monte jusqu'à 1 pendant « montee » (part de
# la cinématique, 0.15 = 15 %), reste à 1, redescend à 0 pendant « descente ».
# « Color Source » d'une couche : 0 = Custom (sa propre couleur), 1 = Before
# (palier d'avant la montée), 2 = After (palier atteint)
static func couleur_de(source: int, perso: Color, ctx: Dictionary) -> Color:
	if source == 1:
		return ctx.get("couleur_avant", perso)
	if source == 2:
		return ctx.get("couleur_apres", perso)
	return perso


static func enveloppe(u: float, fade_in: float, fade_out: float) -> float:
	var entree = 1.0 if fade_in <= 0.0 else smoothstep(0.0, fade_in, u)
	var sortie = 1.0 if fade_out <= 0.0 else 1.0 - smoothstep(1.0 - fade_out, 1.0, u)
	return entree * sortie


# -----------------------------------------------------------------------------
#  Outils communs pour placer les choses à l'écran (utilisés par les couches
#  Slide, Band, Flash). La caméra du jeu peut zoomer : on travaille dans les
#  coordonnées du MONDE, en mesurant l'écran visible.
# -----------------------------------------------------------------------------

# Le rectangle de l'écran visible, en coordonnées du monde
static func ecran_monde(ctx: Dictionary) -> Rect2:
	var vue = ctx.lecteur.get_viewport()
	var inv = vue.get_canvas_transform().affine_inverse()
	var taille = vue.get_visible_rect().size
	var a = inv.xform(Vector2.ZERO)
	var b = inv.xform(taille)
	return Rect2(a, b - a)


# Point visé : 0 = centre de l'écran, 1 = la patate (1er joueur transformé).
# decalage : en part de la HAUTEUR de l'écran (0, -0.25 = un quart d'écran
# plus haut), pour rester pareil quel que soit le zoom.
static func point_cible(ctx: Dictionary, sur_patate: int, decalage: Vector2) -> Vector2:
	var r = ecran_monde(ctx)
	var base = ctx.centre if sur_patate == 1 else r.position + r.size / 2.0
	return base + decalage * r.size.y


# Courbes d'animation (les mêmes noms que les Tweens de Godot).
# t de 0 à 1 -> valeur de 0 à 1 (Back et Elastic dépassent un peu).
# transition : 0 Linear, 1 Sine, 2 Quad, 3 Cubic, 4 Expo, 5 Back, 6 Bounce, 7 Elastic
# sens : 0 In (démarre doucement), 1 Out (arrive doucement), 2 In Out
static func courbe_tween(t: float, transition: int, sens: int) -> float:
	t = clamp(t, 0.0, 1.0)
	if sens == 0:
		return _courbe_in(t, transition)
	if sens == 1:
		return 1.0 - _courbe_in(1.0 - t, transition)
	if t < 0.5:
		return _courbe_in(t * 2.0, transition) / 2.0
	return 1.0 - _courbe_in((1.0 - t) * 2.0, transition) / 2.0


static func _courbe_in(t: float, transition: int) -> float:
	if transition == 1:
		return 1.0 - cos(t * PI / 2.0)
	if transition == 2:
		return t * t
	if transition == 3:
		return t * t * t
	if transition == 4:
		return 0.0 if t <= 0.0 else pow(2.0, 10.0 * (t - 1.0))
	if transition == 5:
		var s = 1.70158
		return t * t * ((s + 1.0) * t - s)
	if transition == 6:
		return 1.0 - _rebond(1.0 - t)
	if transition == 7:
		if t <= 0.0 or t >= 1.0:
			return t
		return -pow(2.0, 10.0 * (t - 1.0)) * sin((t - 1.075) * TAU / 0.3)
	return t


static func _rebond(t: float) -> float:
	if t < 1.0 / 2.75:
		return 7.5625 * t * t
	if t < 2.0 / 2.75:
		t -= 1.5 / 2.75
		return 7.5625 * t * t + 0.75
	if t < 2.5 / 2.75:
		t -= 2.25 / 2.75
		return 7.5625 * t * t + 0.9375
	t -= 2.625 / 2.75
	return 7.5625 * t * t + 0.984375
