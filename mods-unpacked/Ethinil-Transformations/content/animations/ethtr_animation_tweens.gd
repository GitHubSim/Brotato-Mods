extends "res://mods-unpacked/Ethinil-Transformations/content/animations/ethtr_animation.gd"

# Animation « Tweens » : la patate tourne sur elle-même, devient toute
# blanche, puis à la bascule elle grossit d'un coup (« pop ») et reprend ses
# couleurs. C'est l'animation de la Magical Girl.
#
# Un Tween anime une propriété d'une valeur à une autre sur une durée
# (Unity : l'équivalent de DOTween / LeanTween). Les durées sont exprimées en
# PART de la cinématique (0.5 = la moitié), pour marcher aussi bien en version
# longue qu'en version courte.
#
# Deux façons de tourner (réglage Spin Style) :
#   - ROLL : rotation dans le plan de l'écran, comme une roue / une roulade ;
#   - PIROUETTE : rotation autour d'un axe VERTICAL, comme une danseuse.
#     Le jeu est en 2D : il n'y a pas d'axe Y à faire tourner. On imite donc
#     la 3D en écrasant l'image en largeur : scale.x = cos(angle).
#     À 90° l'image n'a plus d'épaisseur (on la voit « de profil »), à 180°
#     scale.x = -1 : on voit son dos (l'image en miroir), puis elle revient.
# Rise Height : elle s'élève un peu pendant qu'elle tourne puis redescend,
# pile au moment de la bascule.

enum SpinStyle { ROLL, PIROUETTE }

export(SpinStyle) var spin_style = SpinStyle.ROLL
export(int) var turns_long = 3                   # tours sur elle-même (version longue)
export(int) var turns_short = 1
export(float) var rise_height = 0.0              # en pixels ; 0 = reste au sol
# Couleur > 1 = « surexposée » : le sprite devient tout blanc
export(Color) var flash_color = Color(4, 4, 4, 1)
export(float, 0.0, 1.0) var whitening_end = 0.5 # part de la cinématique pour devenir blanche
export(float) var growth = 1.3              # taille du « pop » à la bascule
export(float, 0.0, 1.0) var pop_duration = 0.15


func preparer(anim: Node2D, tween: Tween, ctx: Dictionary) -> void:
	var duree: float = ctx.duree
	var switch_point: float = ctx.switch_point
	var turns = turns_long if ctx.longue else turns_short
	# On retient la position et la largeur de départ (la pirouette et la
	# montée sont calculées image par image dans mettre_a_jour)
	anim.set_meta("ethtr_depart_position", anim.position)
	anim.set_meta("ethtr_depart_largeur", anim.scale.x)
	anim.set_meta("ethtr_tours", turns)
	# Roulade : un simple Tween sur la rotation, jusqu'à la bascule
	if spin_style == SpinStyle.ROLL:
		tween.interpolate_property(anim, "rotation", anim.rotation,
			anim.rotation + TAU * turns, duree * switch_point,
			Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	# Devient toute blanche
	tween.interpolate_property(anim, "modulate", anim.modulate,
		flash_color, duree * whitening_end,
		Tween.TRANS_LINEAR, Tween.EASE_IN)
	# BAM : grossit d'un coup...
	tween.interpolate_property(anim, "scale", anim.scale,
		anim.scale * growth, duree * pop_duration,
		Tween.TRANS_BACK, Tween.EASE_OUT, duree * switch_point)
	# ... puis revient à sa taille (sur la fin de la cinématique)...
	tween.interpolate_property(anim, "scale", anim.scale * growth,
		anim.scale, duree * pop_duration,
		Tween.TRANS_SINE, Tween.EASE_IN, duree * (1.0 - pop_duration))
	# ... et à ses couleurs
	tween.interpolate_property(anim, "modulate", flash_color,
		anim.modulate, duree * 0.3,
		Tween.TRANS_LINEAR, Tween.EASE_OUT, duree * switch_point)


# Appelé à chaque image par le lecteur (u : avancement de 0 à 1)
func mettre_a_jour(anim: Node2D, u: float, ctx: Dictionary) -> void:
	if not anim.has_meta("ethtr_depart_position"):
		return
	var depart: Vector2 = anim.get_meta("ethtr_depart_position")
	var switch_point = max(0.01, ctx.switch_point)
	if u >= switch_point:
		# Pirouette et montée finies : tout est pile à sa place pour le « pop ».
		# (Après la bascule, c'est le Tween du pop qui gère la taille.)
		if not anim.has_meta("ethtr_rotation_finie"):
			anim.set_meta("ethtr_rotation_finie", true)
			anim.position = depart
		return
	var p = u / switch_point                  # 0 -> 1 jusqu'à la bascule
	var lisse = 0.5 - 0.5 * cos(PI * p)       # démarre et finit en douceur (comme TRANS_SINE)
	# Montée puis descente : une demi-sinusoïde, en haut au milieu du tour
	anim.position = depart - Vector2(0, rise_height * sin(PI * p))
	if spin_style == SpinStyle.PIROUETTE:
		var angle = TAU * anim.get_meta("ethtr_tours") * lisse
		anim.scale.x = anim.get_meta("ethtr_depart_largeur") * cos(angle)


# Fin de la cinématique : on remet la position (le lecteur remet déjà la
# rotation, la taille, la couleur et le z_index) et on range nos notes.
func finir(anim: Node2D, _ctx: Dictionary) -> void:
	if anim.has_meta("ethtr_depart_position"):
		anim.position = anim.get_meta("ethtr_depart_position")
	for nom in ["ethtr_depart_position", "ethtr_depart_largeur", "ethtr_tours", "ethtr_rotation_finie"]:
		if anim.has_meta(nom):
			anim.remove_meta(nom)
