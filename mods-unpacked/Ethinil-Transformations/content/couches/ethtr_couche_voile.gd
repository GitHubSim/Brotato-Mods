extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# Couche « Voile » : un grand carré de couleur semi-transparent qui assombrit
# l'arène (le bleu nuit de la Magical Girl).
# Polygon2D plutôt que ColorRect : en Godot 3, seuls les nœuds 2D (Node2D)
# ont un z_index, pas les nœuds d'interface (Control).

export(Color) var color = Color(0.06, 0.09, 0.28)
export(float, 0.0, 1.0) var opacity = 0.78
export(float, 0.0, 1.0) var fade_in = 0.15     # part de la cinématique pour apparaître
export(float, 0.0, 1.0) var fade_out = 0.2    # part de la cinématique pour disparaître
export(float) var half_size = 6000.0        # assez grand pour couvrir l'écran


func creer(ctx: Dictionary):
	var voile = Polygon2D.new()
	var c: Vector2 = ctx.centre
	var r = half_size
	voile.polygon = PoolVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r),
		c + Vector2(r, r), c + Vector2(-r, r)])
	voile.color = Color(color.r, color.g, color.b, 0.0)
	voile.z_index = z_index
	return voile


func mettre_a_jour(noeud, u: float, _temps: float, _ctx: Dictionary) -> void:
	noeud.color = Color(color.r, color.g, color.b, opacity * enveloppe(u, fade_in, fade_out))
