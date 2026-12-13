extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# =============================================================================
#  Couche « Band » (bande) : une bande de couleur qui traverse tout l'écran,
#  horizontale ou verticale, qui s'OUVRE (elle s'épaissit depuis une ligne),
#  reste, puis se REFERME. Comme les bandes noires d'un film : on y fait
#  passer un katana, un nom, un éclair…
#
#  « Thickness » : épaisseur ouverte, en part de la hauteur de l'écran.
#  « Edge Color » : un fin liseré de chaque côté (alpha 0 = pas de liseré).
#  Les moments sont en part de la cinématique.
# =============================================================================

export(Color) var color = Color(0, 0, 0)
export(float, 0.0, 1.0) var opacity = 0.85
export(int, "Horizontal", "Vertical") var orientation = 0
export(float, 0.0, 1.0) var thickness = 0.22
export(int, "Screen center", "Potato") var target = 0
export(Vector2) var target_offset = Vector2.ZERO
export(float, 0.0, 1.0) var open_at = 0.0
export(float, 0.0, 1.0) var open_duration = 0.1
export(float, 0.0, 1.0) var close_at = 0.85
export(float, 0.0, 1.0) var close_duration = 0.12
export(Color) var edge_color = Color(1, 1, 1, 0)
# Épaisseur du liseré, en part de la hauteur de l'écran
export(float, 0.0, 0.05) var edge_width = 0.004


func creer(_ctx: Dictionary):
	var n = Node2D.new()
	n.z_index = z_index
	for nom in ["Fond", "Bord1", "Bord2"]:
		var p = Polygon2D.new()
		p.name = nom
		n.add_child(p)
	return n


func mettre_a_jour(noeud, u: float, _temps: float, ctx: Dictionary) -> void:
	# Ouverture 0 -> 1, fermeture 1 -> 0 (Expo : claque comme un rideau)
	var k = courbe_tween((u - open_at) / max(open_duration, 0.0001), 4, 1)
	if u >= close_at:
		k *= 1.0 - courbe_tween((u - close_at) / max(close_duration, 0.0001), 4, 0)
	if u < open_at:
		k = 0.0
	var r = ecran_monde(ctx)
	var c = point_cible(ctx, target, target_offset)
	var demi = thickness * r.size.y / 2.0 * k
	var bord = edge_width * r.size.y
	# Très longue dans l'autre sens : couvre tout l'écran, même avec la caméra
	var longueur = r.size.length() * 2.0
	_rect(noeud.get_node("Fond"), c, demi, longueur, color, opacity)
	var visible_bord = edge_color.a > 0.0 and k > 0.0
	noeud.get_node("Bord1").visible = visible_bord
	noeud.get_node("Bord2").visible = visible_bord
	if visible_bord:
		var dec = Vector2(0, demi) if orientation == 0 else Vector2(demi, 0)
		_rect(noeud.get_node("Bord1"), c - dec, bord / 2.0, longueur, edge_color, edge_color.a)
		_rect(noeud.get_node("Bord2"), c + dec, bord / 2.0, longueur, edge_color, edge_color.a)


# Un rectangle centré sur c : « demi » d'épaisseur de chaque côté, « longueur »
# dans le sens de la bande
func _rect(p: Polygon2D, c: Vector2, demi: float, longueur: float, col: Color, a: float) -> void:
	var dx = longueur if orientation == 0 else demi
	var dy = demi if orientation == 0 else longueur
	p.polygon = PoolVector2Array([c + Vector2(-dx, -dy), c + Vector2(dx, -dy),
		c + Vector2(dx, dy), c + Vector2(-dx, dy)])
	p.color = Color(col.r, col.g, col.b, a)
