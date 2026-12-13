extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# =============================================================================
#  Couche « Shockwave » : une ou plusieurs ondes de choc (anneaux « au sol »,
#  vue de 3/4) qui partent des pieds de chaque patate et s'agrandissent en
#  s'effaçant, avec une lueur autour de la patate. Par défaut au moment de
#  la bascule, de la couleur du palier ATTEINT : le « boum » du Super Guerrier.
#
#  « Texture » : un anneau BLANC (le jeu le teinte). « Glow » : un disque
#  flou blanc, posé sur la patate (facultatif).
# =============================================================================

export(Texture) var texture = null
export(Texture) var glow = null
export(int, "Custom", "Before", "After") var color_source = 2
export(Color) var color = Color(1, 1, 1, 1)

# Quand (part de la cinématique) ; -1 = à la bascule
export(float, -1.0, 1.0) var at = -1.0
export(int, 1, 10) var count = 2
export(float) var delay = 0.12          # secondes entre deux ondes
export(float) var duration = 0.6        # secondes de vie d'une onde
export(float) var size_start = 40.0     # largeur de l'anneau, en pixels
export(float) var size_end = 420.0
export(float, 0.1, 1.0) var perspective = 0.38
export(Vector2) var ground_offset = Vector2(0, 30)
export(float, 0.0, 1.0) var opacity = 0.9
export(float) var glow_size = 130.0
export(float) var glow_duration = 0.5


func creer(ctx: Dictionary):
	var groupe = Node2D.new()
	groupe.z_index = z_index
	var ondes = []
	for joueur in ctx.joueurs:
		if not is_instance_valid(joueur):
			continue
		var liste = []
		for i in count:
			liste.append(_sprite(texture, groupe))
		ondes.append({"joueur": joueur, "anneaux": liste, "lueur": _sprite(glow, groupe)})
	groupe.set_meta("ondes", ondes)
	return groupe


func _sprite(tex, parent):
	if tex == null:
		return null
	var s = Sprite.new()
	s.texture = tex
	s.visible = false
	parent.add_child(s)
	return s


func mettre_a_jour(noeud, _u: float, temps: float, ctx: Dictionary) -> void:
	var moment = (ctx.switch_point if at < 0.0 else at) * ctx.duree
	var t = temps - moment                   # secondes depuis le « boum »
	var c = couleur_de(color_source, color, ctx)
	for o in noeud.get_meta("ondes"):
		if not is_instance_valid(o.joueur):
			continue
		var pied = o.joueur.global_position + ground_offset
		for i in o.anneaux.size():
			var s = o.anneaux[i]
			if s == null:
				continue
			var v = (t - i * delay) / max(duration, 0.01)   # 0 -> 1 pendant sa vie
			s.visible = v >= 0.0 and v < 1.0
			if not s.visible:
				continue
			var lisse = 1.0 - pow(1.0 - v, 3)                # part vite, ralentit
			var largeur = lerp(size_start, size_end, lisse) / s.texture.get_width()
			s.global_position = pied
			s.scale = Vector2(largeur, largeur * perspective)
			s.modulate = Color(c.r, c.g, c.b, opacity * (1.0 - v))
		if o.lueur != null:
			var g = t / max(glow_duration, 0.01)
			o.lueur.visible = g >= 0.0 and g < 1.0
			if o.lueur.visible:
				var k = glow_size / o.lueur.texture.get_width()
				o.lueur.global_position = o.joueur.global_position
				o.lueur.scale = Vector2(k, k)
				o.lueur.modulate = Color(c.r, c.g, c.b, 0.7 * (1.0 - g))
