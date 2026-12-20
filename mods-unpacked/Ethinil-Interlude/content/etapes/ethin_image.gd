extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « IMAGE » : un dessin, ou une scène animée, affiché à l'écran.
#  Avec « Play With Next », il accompagne une phrase ou un dialogue.
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_image_noeud.gd")

# Un dessin…
export(Texture) var image = null
# …ou une scène à soi (.tscn), par exemple avec un AnimationPlayer en
# « Autoplay ». Son point (0, 0) est placé à « Screen Position ».
export(PackedScene) var scene = null

# Durée en secondes. 0 = aussi longtemps que les étapes jouées avec elle.
export(float, 0.0, 60.0) var seconds = 3.0
# Apparition et disparition, en secondes
export(float, 0.0, 5.0) var fade_seconds = 0.4
# Le centre de l'image sur l'écran : (0.5, 0.5) = au milieu
export(Vector2) var screen_position = Vector2(0.5, 0.5)
# Hauteur du dessin, en part de l'écran (pas utilisé pour une scène)
export(float, 0.05, 1.0) var screen_height = 0.5
export(AudioStream) var sound = null


func creer_noeud() -> Node:
	return NOEUD.new()
