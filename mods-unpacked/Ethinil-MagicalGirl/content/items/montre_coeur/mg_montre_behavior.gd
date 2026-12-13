extends PlayerEffectBehavior

# =============================================================================
#  Montre-cœur : sous X % des PV (réglage seuil_pv), une fois par vague.
#    - pour tout le monde : ralentit les ennemis (comme la Montre à gousset du
#      jeu, avec la même fonction EntityService.slow_enemy_time) ;
#    - si on joue la Magical Girl ou la Rose Écarlate : son partenaire surgit
#      et combat à ses côtés (mg_sauveteur.gd).
#
#  Comme la Purification : un « comportement de joueur » que player.gd ajoute
#  à la patate au début de chaque vague. Il écoute le signal health_updated
#  (émis à chaque changement de PV). « Une fois par vague » vient tout seul :
#  la patate (et donc ce nœud) est recréée à chaque vague.
# =============================================================================

const EthmgEffetMontreCoeur = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/effects/mg_effet_montre_coeur.gd")
const EthmgSauveteur = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/items/montre_coeur/mg_sauveteur.gd")

var _effet = null
var _declenche: bool = false


func should_add_on_spawn() -> bool:
	return _trouver_effet() != null


func _ready() -> void:
	_effet = _trouver_effet()
	if _effet == null:
		return
	_parent.connect("health_updated", self, "_sur_vie")


func _sur_vie(_joueur, pv_actuels: int, pv_max: int) -> void:
	if _declenche or pv_actuels <= 0 or _parent.dead:
		return
	if pv_actuels > pv_max * (_effet.seuil_pv / 100.0):
		return
	_declencher()


# TOUCHE DE TEST (réglage « touche_test » de l'effet, à décocher avant de
# publier) : la touche T déclenche la montre tout de suite, autant de fois
# qu'on veut, sans avoir à perdre des PV.
# _unhandled_input reçoit les touches que le jeu n'a pas déjà utilisées.
# echo = la répétition automatique quand on garde la touche enfoncée.
func _unhandled_input(event: InputEvent) -> void:
	if _effet == null or not _effet.touche_test or _parent.dead:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.scancode == KEY_T:
		_declencher()


func _declencher() -> void:
	_declenche = true

	# 1) Pour tout le monde : le temps ralentit pour les ennemis
	EntityService.slow_enemy_time(1.0 - _effet.ralentissement / 100.0, _effet.duree_ralenti)

	# 2) Pour le couple : le partenaire arrive
	var perso = RunData.get_player_character(_player_index)
	if perso == null:
		return
	# En multi, si le partenaire est DÉJÀ joué par un autre joueur, il est
	# déjà là pour de vrai : pas de renfort (le ralentissement reste).
	var partenaire = _effet.id_rose_ecarlate if perso.my_id == _effet.id_magical_girl else _effet.id_magical_girl
	if _partenaire_deja_en_jeu(partenaire):
		return
	var sauveteur = null
	if perso.my_id == _effet.id_magical_girl and _effet.fiche_rose_ecarlate != null:
		var stats = WeaponService.init_ranged_stats(_effet.stats_rose, _player_index, true)
		stats.piercing += _effet.percage_rose
		sauveteur = EthmgSauveteur.new()
		sauveteur.init(_parent, _player_index, _effet.fiche_rose_ecarlate, stats,
			_effet.image_rose, null, _effet.jingle_rose_ecarlate, _effet.duree_sauvetage, _effet.decalage_rose)
	elif perso.my_id == _effet.id_rose_ecarlate and _effet.fiche_magical_girl != null:
		var stats = WeaponService.init_ranged_stats(_effet.stats_sceptre, _player_index, true)
		stats.projectile_scene = _effet.scene_frisbee
		stats.piercing += _effet.percage_frisbee
		sauveteur = EthmgSauveteur.new()
		sauveteur.init(_parent, _player_index, _effet.fiche_magical_girl, stats,
			_effet.image_sceptre, _effet.couleur_frisbee, _effet.jingle_magical_girl, _effet.duree_sauvetage, _effet.decalage_sceptre)
	if sauveteur != null:
		# Rangé dans la scène de combat (pas sur la patate) : il a sa propre position
		Utils.get_scene_node().call_deferred("add_child", sauveteur)


# Un AUTRE joueur de la partie joue-t-il ce personnage ?
func _partenaire_deja_en_jeu(id_perso: String) -> bool:
	for i in RunData.get_player_count():
		if i == _player_index:
			continue
		var autre = RunData.get_player_character(i)
		if autre != null and autre.my_id == id_perso:
			return true
	return false


func _trouver_effet():
	if _player_index < 0:
		return null
	for item in RunData.get_player_items(_player_index):
		for effet in item.effects:
			if effet is EthmgEffetMontreCoeur:
				return effet
	return null
