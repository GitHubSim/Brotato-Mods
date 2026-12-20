extends Node2D

# =============================================================================
#  UN OBJET POSÉ SUR LA CARTE (une statue, une gemme à ramasser…).
#  Rangé avec les personnages (YSort « Entities ») : le plus bas à l'écran
#  passe devant, on peut donc marcher devant et derrière.
#  Sa position est celle de ses PIEDS. Il bloque le passage si on appelle
#  rendre_solide().
# =============================================================================

var hauteur := 150.0
var rayon := 110.0

var _dessin: Sprite
var _tween: Tween
var dernier_arrive = null   # le joueur qui l'a touché
var arme := ""              # weapon_id : l'arme qu'il devient une fois ramassé

var _porteur = null
var _quelqu_un := false
var _corps: StaticBody2D = null
var _boite := Rect2()        # sa hitbox, par rapport à sa position (ses pieds)
var _taille := Vector2.ONE   # l'échelle normale du dessin
var _contour: ShaderMaterial = null
var _pulsation := 0.0        # secondes par battement (0 = ne pulse pas)
var _pulse_couleur := Color.white
var _pulse_temps := 0.0

# Les mêmes que les armes du jeu (weapons/weapon.tscn)
const PARTICULES_MAUDITES = "res://particles/curse/curse_particles.tscn"
const CONTOUR_DES_ARMES = "res://resources/shaders/weapon_outline_shadermat.tres"


func _init() -> void:
	_dessin = Sprite.new()
	_dessin.centered = false
	add_child(_dessin)
	_tween = Tween.new()
	add_child(_tween)


func montrer(image: Texture, miroir := false) -> void:
	_dessin.texture = image
	_dessin.flip_h = miroir
	if image != null:
		_taille = Vector2.ONE * hauteur / image.get_height()
		_dessin.scale = _taille
		# Le bas du dessin, au milieu, sur la position de l'objet
		_dessin.offset = Vector2(-image.get_width() / 2.0, -image.get_height())


# Un point de l'image (0..1) -> la position, par rapport à l'objet
func point_de_l_image(part: Vector2) -> Vector2:
	if _dessin.texture == null:
		return Vector2.ZERO
	var taille = _dessin.texture.get_size()
	return (_dessin.offset + taille * part) * _dessin.scale


# Les particules violettes des armes maudites. Enfant de l'objet (pas du
# dessin, qui est agrandi ou rétréci) : elles gardent leur taille du jeu.
func maudire(part: Vector2) -> void:
	var particules = load(PARTICULES_MAUDITES).instance()
	particules.position = point_de_l_image(part)
	add_child(particules)


# Le contour des armes en jeu (un shader). duplicate() : le .tres est partagé
# par toutes les armes, on ne veut pas changer le leur.
# (Unity : new Material(material) avant de toucher à ses propriétés.)
func contourner(couleur: Color) -> void:
	_contour = load(CONTOUR_DES_ARMES).duplicate()
	_contour.set_shader_param("outline_color_0", couleur)
	_contour.set_shader_param("outline_color_1", Color.transparent)
	_contour.set_shader_param("outline_color_2", Color.transparent)
	_contour.set_shader_param("outline_color_3", Color.transparent)
	_contour.set_shader_param("texture_size", _dessin.texture.get_size())
	_contour.set_shader_param("alpha", 1.0)
	_contour.set_shader_param("desaturation", 0.0)
	_dessin.material = _contour


# Pulse doucement : le contour et l'éclat montent et descendent
func pulser(secondes: float, couleur: Color) -> void:
	_pulsation = secondes
	_pulse_couleur = couleur


# Un corps immobile, sur la couche « obstacles » du jeu (celle des murs) :
# joueurs et ennemis s'y cognent, pas les balles.
# (Unity : un Collider sans Rigidbody.)
# Un rectangle et pas un cercle : sur un cercle, le joueur qui pousse
# glisserait sur le côté.
# Haute aussi : sinon, en poussant, on passe devant ou derrière.
func rendre_solide(cote: float) -> void:
	# Le bas de la boîte dépasse un peu sous les pieds
	_boite = Rect2(-cote / 2.0, -cote * 0.85, cote, cote)
	_corps = StaticBody2D.new()
	_corps.collision_layer = 128   # couche n° 8 = 2 puissance 7
	_corps.collision_mask = 0
	var forme = CollisionShape2D.new()
	forme.shape = RectangleShape2D.new()
	# extents = la MOITIÉ de la largeur et de la hauteur
	forme.shape.extents = _boite.size / 2.0
	_corps.add_child(forme)
	_corps.position = _boite.position + _boite.size / 2.0
	add_child(_corps)


func eclairer(oui: bool) -> void:
	# Au-dessus de 1, la couleur éclaircit l'image
	_dessin.modulate = Color(1.25, 1.2, 1.0) if oui else Color.white


# Du point jusqu'à l'objet (un vecteur ; sa longueur = la distance). Objet
# solide : jusqu'au BORD de sa hitbox ; sinon, jusqu'à ses pieds.
func ecart(point: Vector2) -> Vector2:
	if _corps == null:
		return global_position - point
	var p = point - global_position
	# Le point de la boîte le plus proche : on ramène x et y entre ses bords
	var bord = Vector2(clamp(p.x, _boite.position.x, _boite.end.x), clamp(p.y, _boite.position.y, _boite.end.y))
	return bord - p


func _proche(joueurs: Array, distance: float) -> bool:
	for joueur in joueurs:
		if ecart(joueur.global_position).length() <= distance:
			dernier_arrive = joueur
			return true
	return false


# À appeler avant le jeu : quelqu'un déjà à côté ne compte pas
func oublier(joueurs: Array) -> void:
	_quelqu_un = _proche(joueurs, rayon)


# true UNE fois, quand quelqu'un arrive. Il faut s'éloigner un peu plus loin
# que le rayon avant que ça recompte (sinon, au bord, ça clignoterait).
func on_arrive(joueurs: Array) -> bool:
	if _quelqu_un:
		_quelqu_un = _proche(joueurs, rayon * 1.2)
		return false
	_quelqu_un = _proche(joueurs, rayon)
	return _quelqu_un


# Petit rebond, pour montrer qu'il se passe quelque chose
func rebondir() -> void:
	_tween.remove_all()
	_tween.interpolate_property(_dessin, "scale", _taille * Vector2(1.2, 0.85), _taille, 0.35, Tween.TRANS_BACK, Tween.EASE_OUT)
	_tween.start()


# Plus solide, et une autre image (ou plus rien). On le change de parent : dans
# « sol », tout est dessiné avant les personnages, donc sous leurs pieds.
func devenir_decor(image: Texture, sol: Node) -> void:
	if _corps != null:
		_corps.queue_free()
		_corps = null
	_dessin.modulate = Color.white
	var place = global_position
	get_parent().remove_child(self)
	sol.add_child(self)
	global_position = place
	montrer(image)


# Au-dessus de la tête d'un joueur, qu'il suit ensuite
func brandir(joueur) -> void:
	_porteur = joueur
	rebondir()


func _process(delta: float) -> void:
	if _pulsation > 0.0:
		_pulse_temps += delta
		# 0 -> 1 -> 0 en douceur (un cosinus), une fois par battement
		var f = 0.5 - 0.5 * cos(_pulse_temps / _pulsation * TAU)
		# Au-dessus de 1, la couleur éclaircit l'image
		var c = _pulse_couleur
		_dessin.self_modulate = Color(1.0 + c.r * 0.6 * f, 1.0 + c.g * 0.6 * f, 1.0 + c.b * 0.6 * f)
		if _contour != null:
			_contour.set_shader_param("alpha", 0.3 + 0.7 * f)
	if _porteur != null and is_instance_valid(_porteur):
		global_position = _porteur.global_position + Vector2(0, -75)


# Disparaît en fondu, puis se supprime
func partir(duree := 0.5) -> void:
	if _corps != null:
		_corps.queue_free()
		_corps = null
	_tween.remove_all()
	_tween.interpolate_property(self, "modulate:a", modulate.a, 0.0, duree)
	_tween.interpolate_callback(self, duree, "queue_free")
	_tween.start()
