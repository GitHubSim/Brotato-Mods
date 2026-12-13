extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# =============================================================================
#  Couche « Beams » : des faisceaux de lumière verticaux posés en anneaux
#  concentriques autour de chaque patate. Ils tournent autour d'elle de plus
#  en plus vite en se rapprochant, et convergent au centre pile à la bascule,
#  où ils disparaissent (le Super Guerrier qui monte de palier).
#
#  Les anneaux sont des ellipses « au sol » (vue de 3/4) : un faisceau sur
#  la moitié ARRIÈRE de l'anneau est dessiné derrière la patate, sur la
#  moitié AVANT, devant elle (en transparence, « Front Opacity »). C'est ce
#  qui donne l'impression qu'ils tournent vraiment autour.
#
#  « Texture » : UN faisceau dessiné en BLANC, la base en bas (le jeu le
#  teinte : « Color Source »). « Core » : son cœur lumineux, jamais teinté.
#  La taille de l'image n'a pas d'importance : on l'étire à « Beam Width »
#  et à la hauteur voulue.
#
#  Unity : l'équivalent d'un script qui place des sprites en cercle et les
#  fait orbiter (position = centre + (cos a · rx, sin a · ry)).
# =============================================================================

export(Texture) var texture = null
export(Texture) var core = null
# Couleur : 0 Custom (« Color »), 1 Before (palier d'avant), 2 After (atteint)
export(int, "Custom", "Before", "After") var color_source = 1
export(Color) var color = Color(1, 1, 1, 1)

# Les anneaux : un nombre de faisceaux et un rayon par anneau
export(Array, int) var beams_per_ring = [6, 9]
export(Array, float) var ring_radius = [50.0, 86.0]
# Aplatissement des anneaux (vue de 3/4) : 0.35 = ellipse 3x plus large que haute
export(float, 0.1, 1.0) var perspective = 0.35
# Où sont les pieds par rapport au centre de la patate
export(Vector2) var ground_offset = Vector2(0, 30)

# Les faisceaux (pixels du monde)
export(float) var beam_width = 23.0
export(float) var height_start = 170.0
export(float) var height_end = 360.0

# Le tourbillon : tours faits avant la bascule, et « Spin Curve » > 1 =
# démarre lentement et accélère (2.2 : de plus en plus vite)
export(float) var turns = 2.6
export(float) var spin_curve = 2.2
# Rapprochement : > 1 = reste au large longtemps puis fonce au centre
export(float) var converge_curve = 1.4
export(float, 0.0, 1.0) var fade_in = 0.1
# Part de la fin du trajet où ils s'effacent en arrivant au centre
export(float, 0.0, 1.0) var fade_at_center = 0.15
export(float, 0.0, 1.0) var front_opacity = 0.65
export(float) var flicker = 0.15


# Le nœud : un groupe DERRIÈRE la patate et un DEVANT (z absolus, autour du
# « Potato Z » de la cinématique). Chaque faisceau = un Sprite (+ son cœur).
func creer(ctx: Dictionary):
	var groupe = Node2D.new()
	var z = ctx.get("potato_z", 100)
	var derriere = Node2D.new()
	derriere.z_as_relative = false
	derriere.z_index = z - 1
	var devant = Node2D.new()
	devant.z_as_relative = false
	devant.z_index = z + 1
	groupe.add_child(derriere)
	groupe.add_child(devant)
	if texture == null:
		return groupe
	var hasard = RandomNumberGenerator.new()
	hasard.seed = 2
	var faisceaux = []
	for joueur in ctx.joueurs:
		if not is_instance_valid(joueur):
			continue
		for anneau in beams_per_ring.size():
			var n = beams_per_ring[anneau]
			var rayon = ring_radius[anneau] if anneau < ring_radius.size() else 60.0
			for k in n:
				var f = {
					"joueur": joueur,
					"angle": TAU * k / n + anneau * 0.35,
					"rayon": rayon,
					# les anneaux extérieurs un peu plus fins
					"largeur": beam_width * (1.0 - 0.2 * anneau) * hasard.randf_range(0.85, 1.15),
					"hauteur": hasard.randf_range(0.85, 1.15),
					"phase": hasard.randf(),
					"image": _sprite(texture),
					"coeur": _sprite(core),
				}
				faisceaux.append(f)
	groupe.set_meta("faisceaux", faisceaux)
	groupe.set_meta("derriere", derriere)
	groupe.set_meta("devant", devant)
	return groupe


func _sprite(tex):
	if tex == null:
		return null
	var s = Sprite.new()
	s.texture = tex
	s.centered = false
	# le point d'accroche = le milieu du bas de l'image (la base du faisceau)
	s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	return s


func mettre_a_jour(noeud, u: float, temps: float, ctx: Dictionary) -> void:
	if not noeud.has_meta("faisceaux"):
		return
	var bascule = max(0.01, ctx.switch_point)
	var p = clamp(u / bascule, 0.0, 1.0)            # 0 -> 1 jusqu'à la bascule
	var lisse = 0.5 - 0.5 * cos(PI * p)
	var rapproche = pow(lisse, converge_curve)
	var tour = TAU * turns * pow(p, spin_curve)
	var actif = u < bascule
	var base_alpha = smoothstep(0.0, max(fade_in, 0.001), u)
	base_alpha *= 1.0 - smoothstep(1.0 - fade_at_center, 1.0, p)
	var c = couleur_de(color_source, color, ctx)
	var derriere = noeud.get_meta("derriere")
	var devant = noeud.get_meta("devant")
	for f in noeud.get_meta("faisceaux"):
		if not is_instance_valid(f.joueur):
			continue
		var a = f.angle + tour
		var k = 1.0 - rapproche
		var pied = f.joueur.global_position + ground_offset
		var pos = pied + Vector2(cos(a) * f.rayon * k, sin(a) * f.rayon * perspective * k)
		# moitié arrière de l'anneau (sin < 0) : derrière la patate
		var parent = derriere if sin(a) < 0.0 else devant
		var alpha = base_alpha * (1.0 - flicker + flicker * sin(TAU * (temps * 7.0 + f.phase)))
		if parent == devant:
			alpha *= front_opacity
		var h = lerp(height_start, height_end, p) * f.hauteur
		var w = f.largeur * (1.0 - 0.5 * rapproche)
		for paire in [[f.image, true], [f.coeur, false]]:
			var s = paire[0]
			if s == null:
				continue
			if s.get_parent() != parent:
				if s.get_parent() != null:
					s.get_parent().remove_child(s)
				parent.add_child(s)
			s.visible = actif and alpha > 0.01
			s.global_position = pos
			s.scale = Vector2(w / s.texture.get_width(), h / s.texture.get_height())
			if paire[1]:
				s.modulate = Color(c.r, c.g, c.b, alpha)
			else:
				s.modulate = Color(1, 1, 1, alpha)
