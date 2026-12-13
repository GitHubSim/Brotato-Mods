extends Node2D

# =============================================================================
#  Le nœud qui fait léviter les matériaux (et, en option, les consommables)
#  d'UN joueur (réglages :
#  ethtr_levitation.gd). Il dessine aussi les ombres (_draw).
#
#  Un matériau du jeu (Gold, hérite d'Item) est une Area2D posée au sol avec
#  son image « sprite » en enfant. On ne fait monter QUE l'image : la zone
#  reste au sol, à sa place. À la récolte, on remonte la zone à la hauteur
#  de l'image et on fait comme le jeu : attracted_by = la patate.
# =============================================================================

const BASE_RADIUS = 150.0

var _main
var _player_index: int
var _r
var _joueur
var _hasard = RandomNumberGenerator.new()
var _etats = {}      # matériau -> {h, v, delai, vol (bool), chute (bool), phase}
var _a_remettre = {} # objet récolté (rapetissé) -> taille d'origine de son image
var _temps: float = 0.0


func init(main, player_index: int, reglages, joueur) -> void:
	_main = main
	_player_index = player_index
	_r = reglages
	_joueur = joueur
	_hasard.randomize()
	if joueur.has_signal("took_damage"):
		joueur.connect("took_damage", self, "_touche")
	# La portée normale reste à 150 px (le jeu ne la calcule qu'au début de
	# la vague, dans player.gd : on repasse juste derrière)
	if _r.lock_pickup_range:
		var zone = joueur.get("_item_attract_area")
		if zone != null and zone.has_node("CollisionShape2D"):
			zone.get_node("CollisionShape2D").shape.radius = BASE_RADIUS


func _rayon() -> float:
	var ramassage = RunData.get_player_effect(Keys.pickup_range_hash, _player_index) / 100.0
	var rayon = BASE_RADIUS * max(0.2, 1.0 + ramassage) * _r.multiplicateur(_main.ethtr_palier(_player_index))
	if _r.add_weapon_range:
		rayon += _portee_arme()
	return rayon


# La portée de l'arme qui tape le plus loin (0 sans arme). Chaque arme garde
# ses stats calculées dans « current_stats » (bonus de Portée compris).
func _portee_arme() -> float:
	var maxi = 0.0
	var armes = _joueur.get("current_weapons")
	if armes == null:
		return 0.0
	for arme in armes:
		if is_instance_valid(arme) and arme.get("current_stats") != null:
			maxi = max(maxi, arme.current_stats.max_range)
	return maxi


# Un coup reçu (pas esquivé) : tout ce qui vole retombe
func _touche(_unit, value, _recul, _critique, esquive, _protege, _armure, _args, _type, _un_coup) -> void:
	if esquive or value <= 0:
		return
	for e in _etats.values():
		if e.vol:
			e.chute = true
		e.delai = _hasard.randf_range(0.0, _r.delay_max)


func _process(delta: float) -> void:
	_temps += delta
	if not is_instance_valid(_joueur) or _joueur.dead:
		_tout_relacher()
		return
	var en_charge = _main.ethtr_en_charge(_player_index)
	var rayon2 = pow(_rayon(), 2)
	var actifs = _main.get("_active_golds")
	if actifs == null:
		return
	# Les consommables (fruits, fruits de mutation, caisses) sont des Item
	# comme les matériaux : même image « sprite », même attracted_by. On les
	# ajoute simplement à la liste.
	if _r.lift_consumables:
		var conso = _main.get("_consumables")
		if conso != null:
			actifs = actifs + conso

	# Les matériaux ramassés / disparus : on les oublie (le jeu les recycle)
	for gold in _etats.keys():
		if not is_instance_valid(gold) or not actifs.has(gold):
			var taille = _etats_taille(gold)
			_etats.erase(gold)
			# Recyclé par le jeu pendant qu'il volait : on remet son image au
			# sol et à sa taille, sinon le prochain matériau / fruit
			# apparaîtrait en l'air ou tout petit
			if is_instance_valid(gold) and gold.sprite != null:
				gold.sprite.position = Vector2.ZERO
				gold.sprite.scale = taille
	# Les objets récoltés filent vers la patate en gardant leur petite taille ;
	# une fois ramassés (sortis de la liste), on rend sa taille à l'image
	for objet in _a_remettre.keys():
		if not is_instance_valid(objet) or not actifs.has(objet):
			if is_instance_valid(objet) and objet.sprite != null:
				objet.sprite.scale = _a_remettre[objet]
			_a_remettre.erase(objet)

	for gold in actifs:
		if not is_instance_valid(gold) or not gold.visible:
			continue
		var e = _etats.get(gold)
		if e == null:
			# Candidat : au sol, libre, dans la zone, pendant la charge
			if not en_charge or gold.attracted_by != null or gold.push_back:
				continue
			if gold.global_position.distance_squared_to(_joueur.global_position) > rayon2:
				continue
			e = {"h": 0.0, "v": _hasard.randf_range(_r.speed_min, _r.speed_max),
				"delai": _hasard.randf_range(0.0, _r.delay_max), "vol": false,
				"chute": false, "phase": _hasard.randf() * TAU,
				"taille": gold.sprite.scale}
			_etats[gold] = e

		# Pendant le vol, rien ne peut le détecter (ni la patate, ni le
		# Lootworm). Si le jeu l'attire quand même (fin de vague : tout est
		# aspiré vers la patate ou le sac), on le relâche pour qu'il compte.
		if gold.attracted_by != null and e.vol:
			_relacher(gold)
			continue

		if not e.vol:
			if not en_charge:
				_etats.erase(gold)
				continue
			e.delai -= delta
			if e.delai <= 0.0:
				e.vol = true
				gold.set_deferred("monitorable", false)
			continue

		if not en_charge:
			e.chute = true
		if e.chute:
			e.h -= _r.fall_speed * delta
			if e.h <= 0.0:
				_relacher(gold)
				continue
		else:
			e.h += e.v * delta
			if e.h >= _r.lift_height:
				_recolter(gold, e.h)
				continue
		_placer_image(gold, e)
	update()


func _placer_image(gold, e) -> void:
	var flotte = sin(_temps * 3.0 + e.phase) * _r.float_amount if e.h > 2.0 else 0.0
	var k = max(abs(gold.scale.x), 0.01)
	# L'image est enfant d'une zone tournée et agrandie : on compense
	gold.sprite.position = Vector2(0, -(e.h + flotte)).rotated(-gold.rotation) / k
	var p = clamp(e.h / max(_r.lift_height, 1.0), 0.0, 1.0)
	gold.sprite.scale = e.taille * lerp(1.0, _r.scale_at_top, p)


# Arrivé en haut : il file vers la patate (ramassé comme d'habitude)
func _recolter(gold, h: float) -> void:
	_a_remettre[gold] = _etats[gold].taille
	_etats.erase(gold)
	gold.sprite.position = Vector2.ZERO
	gold.global_position -= Vector2(0, h)
	gold.monitorable = true
	gold.attracted_by = _joueur
	gold.set_physics_process(true)


# Retour au sol, à sa place, redevenu un matériau normal
func _relacher(gold) -> void:
	var taille = _etats_taille(gold)
	_etats.erase(gold)
	if is_instance_valid(gold):
		gold.sprite.position = Vector2.ZERO
		gold.sprite.scale = taille
		gold.set_deferred("monitorable", true)


# Taille et place de l'ombre d'un objet : x = demi-largeur, y = décalage
# sous son centre. Matériaux : « Shadow Size » (ils se ressemblent tous).
# Consommables (fruits, fruits de mutation, caisses) : d'après la taille de
# leur image, pour qu'une caisse ait une ombre de caisse et un fruit une
# ombre de fruit.
func _ombre_objet(objet) -> Vector2:
	if objet is Consumable and objet.sprite != null and objet.sprite.texture != null:
		var t = objet.sprite.texture.get_size() * objet.sprite.scale * objet.scale.abs()
		return Vector2(t.x * 0.4, t.y * 0.4)
	return Vector2(_r.shadow_size, 9.0)


# La taille d'origine de l'image d'un objet suivi (1 si on ne la connaît pas)
func _etats_taille(gold) -> Vector2:
	var e = _etats.get(gold)
	return e.taille if e != null else Vector2.ONE


func _tout_relacher() -> void:
	for gold in _etats.keys():
		_relacher(gold)
	for objet in _a_remettre.keys():
		if is_instance_valid(objet) and objet.sprite != null:
			objet.sprite.scale = _a_remettre[objet]
	_a_remettre.clear()
	update()


func _exit_tree() -> void:
	_tout_relacher()


# Les ombres : une ellipse au sol sous chaque matériau en l'air
func _draw() -> void:
	for gold in _etats.keys():
		var e = _etats[gold]
		if not e.vol or not is_instance_valid(gold):
			continue
		var p = clamp(e.h / max(_r.lift_height, 1.0), 0.0, 1.0)
		var k = lerp(1.0, _r.shadow_min, p)
		var c = _r.shadow_color
		c.a *= lerp(1.0, 0.5, p)
		var ombre = _ombre_objet(gold)
		draw_set_transform(gold.global_position - global_position + Vector2(0, ombre.y), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, ombre.x * k, c)
