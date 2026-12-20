extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « MOUVEMENT DE CAMÉRA ». On choisit un mouvement tout fait et on
#  règle sa durée. La caméra reste où on l'a mise pour les étapes suivantes ;
#  à la fin de l'interlude, elle revient toute seule.
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_mouvement_camera_noeud.gd")

# To Map Point     : va vers un endroit de la carte (Map Point, Zoom)
# Back To Players  : revient sur les joueurs
# Zoom In / Out    : s'approche / s'éloigne sans se déplacer (Zoom)
# Travel …         : glisse dans une direction (Distance)
# Show Whole Map   : recule jusqu'à voir toute la carte
# (Nouvelles valeurs toujours À LA FIN : un .tres garde le numéro.)
enum Movement {
	TO_MAP_POINT, BACK_TO_PLAYERS, ZOOM_IN, ZOOM_OUT,
	TRAVEL_LEFT, TRAVEL_RIGHT, TRAVEL_UP, TRAVEL_DOWN, SHOW_WHOLE_MAP
}
export(Movement) var movement = Movement.TO_MAP_POINT

# 0 = plan coupé (la caméra y est tout de suite)
export(float, 0.0, 20.0) var seconds = 2.0
# Décoché : démarre et s'arrête en douceur. Coché : toujours à la même
# vitesse (un long travelling, par exemple).
export(bool) var constant_speed = false

# To Map Point : (0, 0) = coin haut gauche, (0.5, 0.5) = centre,
# (1, 1) = coin bas droite
export(Vector2) var map_point = Vector2(0.5, 0.5)
# To Map Point : 1 = normal, 2 = deux fois plus près.
# Zoom In / Out : combien de fois plus près / plus loin que maintenant.
export(float, 0.25, 4.0) var zoom = 1.5
# Travel : en largeurs (ou hauteurs) d'écran. 0.5 = un demi-écran
export(float, 0.05, 5.0) var distance = 0.5


func creer_noeud() -> Node:
	return NOEUD.new()
