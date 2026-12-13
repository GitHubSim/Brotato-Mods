extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# =============================================================================
#  Couche « Flash » : tout l'écran s'illumine d'une couleur d'un coup, puis
#  revient. Pour l'impact d'un éclair, le « BAM » d'une transformation…
#
#  « At » : le moment du flash, en part de la cinématique ; -1 = au moment
#  fort (« Switch Point » de la cinématique).
#  « Rise » / « Fall » : temps pour monter / redescendre, en SECONDES (un
#  flash doit rester court, même dans une longue cinématique).
# =============================================================================

export(Color) var color = Color(1, 1, 1)
export(float, 0.0, 1.0) var opacity = 0.9
export(float, -1.0, 1.0) var at = -1.0
export(float, 0.0, 2.0) var rise = 0.03
export(float, 0.0, 2.0) var fall = 0.35


func creer(_ctx: Dictionary):
	var p = Polygon2D.new()
	p.z_index = z_index
	p.color = Color(color.r, color.g, color.b, 0.0)
	return p


func mettre_a_jour(noeud, u: float, temps: float, ctx: Dictionary) -> void:
	var r = ecran_monde(ctx).grow(200.0)
	noeud.polygon = PoolVector2Array([r.position, Vector2(r.end.x, r.position.y),
		r.end, Vector2(r.position.x, r.end.y)])
	var moment = ctx.switch_point if at < 0.0 else at
	# Secondes depuis (ou avant) le moment du flash
	var t = temps - moment * ctx.duree
	var k = 0.0
	if t >= -rise and t < 0.0:
		k = 1.0 + t / max(rise, 0.0001)
	elif t >= 0.0:
		k = 1.0 - t / max(fall, 0.0001)
	noeud.color = Color(color.r, color.g, color.b, opacity * clamp(k, 0.0, 1.0))
