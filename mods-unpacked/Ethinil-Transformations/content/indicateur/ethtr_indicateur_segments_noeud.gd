extends "res://mods-unpacked/Ethinil-Transformations/content/indicateur/ethtr_indicateur_noeud.gd"

# =============================================================================
#  Le nœud qui dessine un indicateur en mode SEGMENTS (réglages : section
#  « Mode SEGMENTS » de ethtr_indicateur.gd).
#
#  Il HÉRITE du nœud de base : le placement à l'écran (_placer), le
#  masquage hors vague et le calcul de la progression restent les mêmes.
#  Il remplace seulement afficher(p), appelé à chaque image avec p (0..1).
#
#  Rappel Godot 3 : _ready() du script parent est appelé tout seul AVANT
#  celui-ci (pas besoin de ._ready()). Le parent a donc déjà créé _pivot.
#
#  Tout est construit dans « _toile », un Control à la taille de l'image
#  « Frame », puis réduit à « Size » (rect_scale) : les positions des
#  réglages sont donc en pixels de l'image du cadre.
#
#  Unity : un prefab d'UI avec plusieurs Image enfants, et un script qui
#  allume / colore / remplace leurs sprites.
# =============================================================================

var _toile: Control
var _cases = []            # les cases allumées (TextureRect teintés)
var _reflets = []          # leurs reflets (non teintés)
# Cases DESSINÉES (« Segment Images ») : rangées dans un calque à part, pour
# pouvoir les reconstruire quand leur nombre change (« Segment Count By Stat »)
var _dessinees: bool = false
var _calque: Control
var _vides = []            # TextureRect : la case vide, dessous
var _pleins = []           # TextureProgress : la case pleine, qui se remplit
var _nb_cases: int = 0
var _icone: TextureRect
var _icone_source = null    # dernière image reçue (pour ne recadrer qu'une fois)
var _recadrages = {}        # image d'origine -> image recadrée (cache)
var _chiffres = []         # un TextureRect par position (AtlasTexture)
var _eteints = []          # les chiffres « éteints » dessous
var _image_max: TextureRect
var _alerte: TextureRect

# Fin du compteur : 0 = pas au max, 1 = clignote, 2 = terminé (image max)
var _etape_max: int = 0
var _chrono_max: float = 0.0
var _premiere_image: bool = true
var _chrono_alerte: float = 0.0
var _dernier_bip: int = -1
var _force_alerte: float = 0.0


func _ready() -> void:
	var r = _reglages
	_toile = Control.new()
	_toile.mouse_filter = MOUSE_FILTER_IGNORE
	_pivot.add_child(_toile)
	if r.frame != null:
		_toile.rect_size = r.frame.get_size()
		_toile.rect_scale = r.size / r.frame.get_size()
		_simple(r.frame, Vector2.ZERO)

	if not r.segment_images.empty():
		# Cases dessinées : un calque à elles, juste au-dessus du cadre
		_dessinees = true
		_calque = Control.new()
		_calque.mouse_filter = MOUSE_FILTER_IGNORE
		_toile.add_child(_calque)
		_construire(_nombre_voulu())
	else:
		# Les cases : toutes créées d'avance, on les allume en les rendant visibles
		for i in r.segment_count:
			var pos = r.segment_position + r.segment_step * i
			_cases.append(_simple(r.segment_image, pos))
			_reflets.append(_simple(r.segment_shine, pos))

	if r.show_icon:
		_icone = TextureRect.new()
		_icone.mouse_filter = MOUSE_FILTER_IGNORE
		_icone.expand = true
		_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icone.rect_size = Vector2(r.icon_size, r.icon_size)
		_icone.rect_position = r.icon_center - _icone.rect_size / 2.0
		_toile.add_child(_icone)

	if not r.counter_values.empty() and r.counter_digits != null:
		for j in r.counter_digit_count:
			var pos = r.counter_position + Vector2(r.counter_spacing * j, 0)
			_eteints.append(_chiffre(10, pos))
			_chiffres.append(_chiffre(0, pos))

	if r.max_image != null:
		_image_max = _simple(r.max_image, Vector2.ZERO)
		_image_max.visible = false
	if r.alert_image != null:
		_alerte = _simple(r.alert_image, Vector2.ZERO)
		_alerte.modulate.a = 0.0


# Nombre de cases voulu : fixe, ou selon une stat (relu à chaque image ;
# la stat ne bouge qu'en boutique)
func _nombre_voulu() -> int:
	var r = _reglages
	if r.segment_count_by_stat != null:
		return int(max(1, round(r.segment_count_by_stat.valeur(_player_index))))
	return r.segment_count


# (Re)crée les cases dessinées : d'abord toutes les cases vides, puis toutes
# les pleines par-dessus (un contour voisin ne recouvre jamais une case
# pleine). Une case pleine est un TextureProgress : comme une barre de vie,
# il ne montre que le bas de son image (value 0 = rien, 1 = toute l'image).
# Unity : une Image en « Filled », Fill Method Vertical, Fill Origin Bottom.
func _construire(n: int) -> void:
	var r = _reglages
	for enfant in _calque.get_children():
		enfant.queue_free()
	_vides.clear()
	_pleins.clear()
	for i in n:
		if not r.segment_empty_images.empty():
			var vide = TextureRect.new()
			vide.mouse_filter = MOUSE_FILTER_IGNORE
			vide.texture = r.segment_empty_images[i % r.segment_empty_images.size()]
			vide.rect_position = r.segment_position + r.segment_step * i
			_calque.add_child(vide)
			_vides.append(vide)
	for i in n:
		var plein = TextureProgress.new()
		plein.mouse_filter = MOUSE_FILTER_IGNORE
		plein.texture_progress = r.segment_images[i % r.segment_images.size()]
		plein.fill_mode = TextureProgress.FILL_BOTTOM_TO_TOP
		plein.min_value = 0.0
		plein.max_value = 1.0
		plein.step = 0.0
		plein.rect_position = r.segment_position + r.segment_step * i
		_calque.add_child(plein)
		_pleins.append(plein)
	_nb_cases = n
	# Sans cadre : la toile prend la taille des cases, à la hauteur « Size.y »
	# (sans dépasser « Size.x » en largeur)
	if r.frame == null:
		var taille = r.segment_position + r.segment_step * (n - 1) + r.segment_images[0].get_size()
		_toile.rect_size = taille
		var e = r.size.y / max(1.0, taille.y)
		if taille.x * e > r.size.x:
			e = r.size.x / max(1.0, taille.x)
		_toile.rect_scale = Vector2(e, e)


# Une image à sa taille réelle, posée en « pos » dans la toile
func _simple(texture, pos: Vector2) -> TextureRect:
	var t = TextureRect.new()
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.texture = texture
	t.rect_position = pos
	_toile.add_child(t)
	return t


# Un chiffre : une AtlasTexture = un morceau (« region ») de la planche
func _chiffre(n: int, pos: Vector2) -> TextureRect:
	var atlas = AtlasTexture.new()
	atlas.atlas = _reglages.counter_digits
	var t = _simple(atlas, pos)
	_region(t, n)
	return t


func _region(t: TextureRect, n: int) -> void:
	var planche = _reglages.counter_digits
	var l = planche.get_width() / 11.0
	t.texture.region = Rect2(l * n, 0, l, planche.get_height())


func afficher(p: float) -> void:
	# Le parent teinte tout le nœud de la couleur du palier : ici on teinte
	# case par case, donc on annule
	modulate = Color(1, 1, 1, 1)
	var dt = get_process_delta_time()
	var r = _reglages

	# 1. Les cases
	if _dessinees:
		_afficher_dessinees(p)
	else:
		_afficher_teintees(p)

	# 2. Le visage du palier visé
	if _icone != null:
		var source = _main.ethtr_visage_vise(_player_index, r.icon_face_rank)
		if source != _icone_source:
			_icone_source = source
			_icone.texture = _recadrer(source) if r.icon_trim else source

	# 3. Le compteur
	if not _chiffres.empty():
		_compteur(p, dt)

	# 4. L'alerte : clignote tant que le déclencheur la signale, puis s'éteint
	if _alerte != null:
		if _main.ethtr_alerte(_player_index):
			_chrono_alerte += dt
			_force_alerte = 0.5 - 0.5 * cos(_chrono_alerte * TAU * r.alert_blink_speed)
			# Un bip par clignotement (le 1er tout de suite)
			var cycle = int(floor(_chrono_alerte * r.alert_blink_speed + 0.5))
			if r.alert_sound != null and cycle != _dernier_bip:
				_dernier_bip = cycle
				SoundManager.play(r.alert_sound, r.alert_sound_volume)
		else:
			_chrono_alerte = 0.0
			_dernier_bip = -1
			_force_alerte = max(0.0, _force_alerte - dt * 4.0)
		_alerte.modulate.a = _force_alerte

	_premiere_image = false


# Cases dessinées : chacune montre sa part de p (la case 3 sur 6 est
# pleine quand p >= 3/6, à moitié quand p = 2,5/6…)
func _afficher_dessinees(p: float) -> void:
	var r = _reglages
	var voulu = _nombre_voulu()
	if voulu != _nb_cases:
		_construire(voulu)
	var teinte = Color(1, 1, 1, 1)
	var palier = _main.ethtr_palier_atteint(_player_index) if _main.has_method("ethtr_palier_atteint") else null
	if palier != null and palier.tier_name in r.dim_during_tiers:
		teinte = r.dim_color
	_aligner()
	var remplies = p * _nb_cases
	for i in _nb_cases:
		var v = clamp(remplies - i, 0.0, 1.0)
		if not r.segment_partial_fill:
			v = 1.0 if v >= 0.9999 else 0.0
		_pleins[i].value = v
		_pleins[i].modulate = teinte


# Sans cadre, la jauge peut être moins large que sa boîte (« Size ») : moins
# de cases. On la cale du côté de l'écran où se trouve la boîte, pour
# qu'elle longe ce qu'elle accompagne : à gauche pour J1 / J3, à droite pour
# J2 / J4 (et pour les bords droits), au centre pour une boîte au milieu
# (sous le chrono). Recalculé à chaque image, comme le placement.
func _aligner() -> void:
	var r = _reglages
	if r.frame != null:
		return
	var libre = r.size.x - _toile.rect_size.x * _toile.rect_scale.x
	var x = 0.0
	if libre > 0.0:
		var ecran = get_viewport_rect().size.x
		var centre = rect_global_position.x + r.size.x / 2.0
		if centre > ecran * 2.0 / 3.0:
			x = libre
		elif centre > ecran / 3.0:
			x = libre / 2.0
	_toile.rect_position.x = x


# Cases teintées (cadre + une case blanche répétée, ex. le Super Guerrier)
func _afficher_teintees(p: float) -> void:
	var r = _reglages
	var n = _cases.size()
	var allumees = int(floor(p * n + 0.0001))
	var couleur_palier = _main.ethtr_couleur_jauge(_player_index)
	if couleur_palier.a <= 0.0:
		couleur_palier = Color(1, 1, 1, 1)
	for i in n:
		var on = i < allumees
		_cases[i].visible = on
		_reflets[i].visible = on
		if on:
			var c = couleur_palier
			if r.segment_gradient != null:
				c = r.segment_gradient.interpolate(float(i) / max(n - 1, 1))
			_cases[i].modulate = Color(c.r, c.g, c.b, 1.0)


# Une AtlasTexture limitée aux pixels visibles de l'image.
# get_data() renvoie l'image elle-même (Image), et get_used_rect() le plus
# petit rectangle qui contient tous ses pixels non transparents.
# Unity : l'équivalent du « Tight » d'un sprite, calculé à la volée.
func _recadrer(texture):
	if texture == null:
		return null
	if _recadrages.has(texture):
		return _recadrages[texture]
	var resultat = texture
	var image = texture.get_data()
	if image != null:
		var zone = image.get_used_rect()
		if zone.size.x > 0 and zone.size.y > 0:
			resultat = AtlasTexture.new()
			resultat.atlas = texture
			resultat.region = zone
	_recadrages[texture] = resultat
	return resultat


func _compteur(p: float, dt: float) -> void:
	var r = _reglages
	var valeurs = r.counter_values
	var palier = _main.ethtr_palier(_player_index)
	var nb = _main.ethtr_nombre_paliers(_player_index)
	var au_max = nb > 0 and palier >= nb

	var v
	if au_max:
		v = valeurs[int(min(nb, valeurs.size() - 1))]
	else:
		var a = valeurs[int(min(palier, valeurs.size() - 1))]
		var b = valeurs[int(min(palier + 1, valeurs.size() - 1))]
		v = int(round(lerp(float(a), float(b), p)))

	# Fin : déjà au max en arrivant (vague suivante) = directement l'image
	if au_max and _etape_max == 0 and r.max_image != null:
		_etape_max = 2 if _premiere_image else 1
		_chrono_max = 0.0

	var montrer = true
	if _etape_max == 1:
		_chrono_max += dt
		montrer = int(_chrono_max / 0.12) % 2 == 0      # clignote
		if _chrono_max >= r.max_blink_time:
			_etape_max = 2
	if _etape_max == 2:
		for t in _chiffres + _eteints:
			t.visible = false
		_image_max.visible = true
		return

	var texte = str(int(min(v, pow(10, _chiffres.size()) - 1)))
	var debut = _chiffres.size() - texte.length()   # aligné à droite
	for j in _chiffres.size():
		var t = _chiffres[j]
		if j < debut:
			t.visible = false
		else:
			_region(t, int(texte[j - debut]))
			t.visible = montrer
