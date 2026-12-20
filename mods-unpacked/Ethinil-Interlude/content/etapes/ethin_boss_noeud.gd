extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_jouable_noeud.gd"

# =============================================================================
#  ÉTAPE « BOSS » : ce qui se passe. La vague est retenue, mais
#  l'EntitySpawner du jeu marche toujours : on lui demande un boss, et le jeu
#  s'occupe du reste (attaques, barre de vie, butin, mort du joueur).
# =============================================================================

var _boss = null
var _statue = null   # l'objet dont il prend la place
var _vaincu := false
var _trop_tard := false
var _vague_baissee := false
var _duree_vague := 0.0
var _seconde := 0.0


func preparer_jeu() -> void:
	lecteur.noter_reprise(recette)
	_statue = lecteur.objet_au_point(recette.map_point)
	if recette.clear_map:
		lecteur.ranger_les_objets(_statue)
	# Dans le jeu, tuer le dernier boss de la DERNIÈRE vague termine la
	# partie. Juste avant la vague 20, notre boss la ferait donc gagner :
	# le temps du combat, on fait croire qu'on est une vague plus tôt.
	if RunData.current_wave >= RunData.nb_of_waves:
		RunData.current_wave -= 1
		_vague_baissee = true
	_duree_vague = main._wave_timer.wait_time
	lecteur.poser_les_structures(true)
	var scene = recette.boss_scene
	if scene == null:
		scene = Utils.get_rand_element(ZoneService.get_elites_from_zone(ZoneService.current_zone.my_id)).scene
	var _e = main._entity_spawner.connect("enemy_respawned", self, "_sur_apparition")
	var point = lecteur.point_de_la_carte(recette.map_point)
	if recette.look != null:
		# La position d'un boss est celle de son CENTRE, celle de nos objets
		# est celle de leurs pieds
		point.y -= recette.look_height / 2.0
	var demande = SpawnRequest.new(EntityType.BOSS, scene, point)
	main._entity_spawner.spawn_entity_birth(demande)


# Signal du jeu, pour chaque ennemi qui apparaît : on attend notre boss
func _sur_apparition(ennemi) -> void:
	if _boss != null or not ennemi is Boss:
		return
	_boss = ennemi
	if is_instance_valid(_statue):
		_statue.devenir_decor(recette.leftover_image, main._gpe_container)
	var _e = _boss.connect("died", self, "_sur_mort")
	if recette.health_percent != 100:
		_boss.max_stats.health = int(max(1, _boss.max_stats.health * recette.health_percent / 100.0))
		_boss.current_stats.health = _boss.max_stats.health
	if recette.contact_damage_percent != 100:
		_boss.current_stats.damage = int(max(1, round(_boss.current_stats.damage * recette.contact_damage_percent / 100.0)))
		_boss._hitbox.damage = _boss.current_stats.damage
	if not recette.drop_crate:
		# « stats » est une ressource PARTAGÉE par tous les boss de ce type : on
		# en fait une copie, sinon plus aucun n'aurait de caisse (Unity : pareil
		# quand on modifie un ScriptableObject)
		_boss.stats = _boss.stats.duplicate()
		_boss.stats.can_drop_consumables = false
	if recette.look != null:
		_boss.sprite.texture = _redimensionner(recette.look, recette.look_height)


# On change la taille de l'IMAGE, pas celle du nœud : les animations du jeu
# s'en servent déjà
func _redimensionner(texture: Texture, hauteur: float) -> Texture:
	var image = texture.get_data()
	if image.is_compressed():
		image.decompress()
	var largeur = int(texture.get_width() * hauteur / texture.get_height())
	image.resize(largeur, int(hauteur), Image.INTERPOLATE_LANCZOS)
	var resultat = ImageTexture.new()
	resultat.create_from_image(image)
	return resultat


func _sur_mort(_entite, args) -> void:
	# Pas si c'est le jeu qui vide la salle (le joueur est mort)
	if args.cleaning_up or _trop_tard:
		return
	_vaincu = true
	if recette.dropped_object != null:
		# Après l'image en cours : on est au milieu d'un calcul de collision
		call_deferred("_lacher", _boss.global_position)


func _lacher(point: Vector2) -> void:
	if recette.look != null:
		point.y += recette.look_height * 0.35   # du centre vers les pieds
	# Jamais collé au bord de la carte
	var carte = ZoneService.get_current_zone_rect().grow(-80)
	point.x = clamp(point.x, carte.position.x, carte.end.x)
	point.y = clamp(point.y, carte.position.y, carte.end.y)
	var objet = recette.OBJET.new()
	objet.hauteur = recette.dropped_object.height
	objet.rayon = recette.dropped_object.radius
	objet.montrer(recette.dropped_object.image)
	lecteur.lacher(recette, objet, point)
	objet.rebondir()


# À l'image d'après : le jeu a fini de traiter la mort du boss
func jouer(delta: float) -> void:
	# Tourelles et mines : chaque seconde, le jeu calcule le temps écoulé
	# (durée de la vague - temps restant) et pose une mine s'il est multiple
	# de 12, par exemple. Notre chrono est arrêté : le temps écoulé resterait à
	# 0, multiple de tout, donc une mine par SECONDE. On le fait avancer en
	# allongeant la durée, remise comme avant à la fin.
	_seconde += delta
	if _seconde >= 1.0:
		_seconde -= 1.0
		main._wave_timer.wait_time += 1.0
	if _vaincu:
		_remettre_la_vague()
		reussir()


func temps_ecoule() -> void:
	_trop_tard = true   # il disparaît, mais il n'est pas vaincu
	_remettre_la_vague()
	if is_instance_valid(_boss) and not _boss.dead:
		_boss.can_drop_loot = false
		_boss.die()


func _remettre_la_vague() -> void:
	main._wave_timer.wait_time = _duree_vague
	lecteur.poser_les_structures(false)
	if _vague_baissee:
		_vague_baissee = false
		RunData.current_wave += 1
