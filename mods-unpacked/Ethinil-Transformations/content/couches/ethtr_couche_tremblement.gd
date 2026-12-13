extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# =============================================================================
#  Couche « Shake » : fait trembler l'écran (la caméra du jeu) pendant la
#  cinématique. Par défaut au moment de la bascule (le flash blanc).
#
#  Le jeu a son propre tremblement (global/screenshaker.gd, quand on prend
#  un coup), mais il est figé pendant la cinématique (le jeu est en pause).
#  On décale donc nous-mêmes la caméra (Camera2D.offset). Comme le jeu, on
#  respecte l'option « Tremblement de l'écran » des réglages.
#  Après la cinématique, le jeu remet lui-même la caméra en place.
#
#  Unity : l'équivalent d'un « camera shake » qui décale la caméra au hasard
#  à chaque image, de moins en moins fort.
# =============================================================================

# Quand (part de la cinématique) ; -1 = à la bascule
export(float, -1.0, 1.0) var at = -1.0
export(float) var duration = 0.45       # secondes
export(float) var intensity = 7.0       # décalage maximum, en pixels
# Le tremblement s'atténue jusqu'à la fin (sinon : constant puis arrêt net)
export(bool) var fade_out = true


func creer(ctx: Dictionary):
	var n = Node.new()
	n.set_meta("camera", ctx.scene.get("_camera") if ctx.scene != null else null)
	return n


func mettre_a_jour(noeud, _u: float, temps: float, ctx: Dictionary) -> void:
	var camera = noeud.get_meta("camera")
	if camera == null or not is_instance_valid(camera):
		return
	if not ProgressData.settings.get("screenshake", true):
		return
	var moment = (ctx.switch_point if at < 0.0 else at) * ctx.duree
	var t = temps - moment                  # secondes depuis le début du tremblement
	if t < 0.0:
		return
	if t >= duration:
		if not noeud.has_meta("fini"):
			noeud.set_meta("fini", true)
			camera.offset = Vector2.ZERO
		return
	var k = intensity * ((1.0 - t / max(duration, 0.01)) if fade_out else 1.0)
	camera.offset = Vector2(rand_range(-k, k), rand_range(-k, k))
