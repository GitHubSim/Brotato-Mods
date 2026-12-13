extends "res://mods-unpacked/Ethinil-Transformations/content/couches/ethtr_couche.gd"

# Couche « Éventail » : une image qui « pousse » depuis les pieds de chaque
# patate transformée (l'arc-en-ciel de la Magical Girl), ondule doucement et
# s'illumine à la bascule.
# Le point de pivot est le MILIEU DU BORD DU BAS de l'image : dessinez la
# pointe de votre éventail à cet endroit.

export(Texture) var texture = null
export(float) var length = 560.0                 # hauteur finale, en pixels
export(Vector2) var offset = Vector2(0, 35)      # position de la pointe par rapport à la patate
export(float, 0.0, 1.0) var growth_end = 0.3       # part de la cinématique pour finir de pousser
export(float) var wave_amount = 0.05                # amplitude du balancement (radians)
export(float) var wave_speed = 1.7
export(float) var glow = 0.9                      # surexposition à la bascule (0 = aucune)
export(float, 0.0, 1.0) var opacity = 0.95
export(float, 0.0, 1.0) var fade_in = 0.15
export(float, 0.0, 1.0) var fade_out = 0.2


func creer(ctx: Dictionary):
	var groupe = Node2D.new()
	groupe.z_index = z_index
	if texture == null:
		return groupe
	for joueur in ctx.joueurs:
		if not is_instance_valid(joueur):
			continue
		var image = Sprite.new()
		image.texture = texture
		image.centered = false
		image.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
		image.position = joueur.global_position + offset
		image.scale = Vector2.ZERO
		groupe.add_child(image)
	return groupe


func mettre_a_jour(noeud, u: float, temps: float, ctx: Dictionary) -> void:
	if texture == null:
		return
	var env = enveloppe(u, fade_in, fade_out)
	var pousse = smoothstep(0.0, growth_end, u) if growth_end > 0.0 else 1.0
	var e = 0.0
	if u > ctx.switch_point:
		e = glow * exp(-(u - ctx.switch_point) * 12.0)
	var size = length / texture.get_height()
	for image in noeud.get_children():
		image.scale = Vector2(size * (0.6 + 0.4 * pousse), size * pousse)
		image.rotation = sin(temps * wave_speed) * wave_amount
		image.modulate = Color(1 + e, 1 + e, 1 + e, opacity * env)
