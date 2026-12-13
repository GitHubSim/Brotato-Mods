extends Control

# =============================================================================
#  Les TRAITS qui relient chaque anneau à sa pièce sur le dessin du mecha.
#
#  Un simple Control qui dessine des lignes (draw_line) : la fenêtre lui
#  donne la liste des traits [départ, arrivée, couleur] dans « traits », puis
#  appelle update() pour qu'il se redessine.
#  Au bout côté mecha : un petit point, pour bien voir où est la pièce.
#
#  Il est posé ENTRE le dessin du mecha et les anneaux (ordre des enfants :
#  le premier est dessiné en dessous) : les traits passent sur le mecha mais
#  sous les anneaux.
# =============================================================================

var traits: Array = []   # [[Vector2 départ, Vector2 arrivée, Color], …]


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	for t in traits:
		var depart: Vector2 = t[0]
		var arrivee: Vector2 = t[1]
		var couleur: Color = t[2]
		# Un contour sombre sous le trait, pour qu'il se voie sur le dessin
		draw_line(depart, arrivee, Color(0, 0, 0, 0.6), 5.0, true)
		draw_line(depart, arrivee, couleur, 2.5, true)
		draw_circle(arrivee, 6.0, Color(0, 0, 0, 0.6))
		draw_circle(arrivee, 4.0, couleur)
