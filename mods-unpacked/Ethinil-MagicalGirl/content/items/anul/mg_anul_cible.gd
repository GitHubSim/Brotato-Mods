extends ClosestEnemyTargetBehavior

# =============================================================================
#  Comment Anul choisit sa cible, par ordre de priorité :
#    1. un alien à butin (is_loot) : un chat porte-bonheur file vers le trésor ;
#    2. un élite ou un boss (classe Boss du jeu ; les élites en sont aussi) ;
#    3. sinon, comme le rat : l'ennemi le plus proche (script du jeu).
#
#  On hérite du script du rat (closest_enemy_target_behavior.gd) et on ne
#  réécrit que update_target(). Pour les priorités 1 et 2 on cherche sur TOUTE
#  la carte (pas seulement dans sa zone) : elle traverse l'écran pour ça.
# =============================================================================

const DELAI_VERIF = 0.5   # toutes les X s, on regarde si une cible prioritaire est apparue
var _compteur: float = 0.0


func update_target():
	var prioritaire = _cible_prioritaire()
	if prioritaire == null:
		.update_target()   # pas de priorité : le choix du rat
		return
	if prioritaire == _parent.current_target:
		return
	_oublier_cible_actuelle()
	_parent.current_target = prioritaire
	# Même « inscription » que le jeu : il note qui vise qui, et il nous
	# prévient si la cible meurt ou se fait charmer
	PetService.add_target_for_pet(prioritaire, _pet_id_hash)
	if not prioritaire.is_connected("died", self, "on_current_target_died"):
		var _e = prioritaire.connect("died", self, "on_current_target_died")
	if prioritaire.has_signal("charmed") and not prioritaire.is_connected("charmed", self, "on_current_target_charmed"):
		var _e2 = prioritaire.connect("charmed", self, "on_current_target_charmed")
	emit_signal("target_found", self)


# Le jeu ne change de cible que quand l'actuelle meurt. Nous, on vérifie
# régulièrement si un alien à butin ou un élite vient d'apparaître.
func _physics_process(delta: float) -> void:
	if _parent == null:
		return
	_compteur += delta
	if _compteur < DELAI_VERIF:
		return
	_compteur = 0.0
	var prioritaire = _cible_prioritaire()
	if prioritaire != null and prioritaire != _parent.current_target:
		update_target()


func _cible_prioritaire():
	if _parent._entity_spawner_ref == null:
		return null
	var butin = null
	var costaud = null
	var d_butin = INF
	var d_costaud = INF
	for e in _parent._entity_spawner_ref.get_all_enemies(false):
		if not is_instance_valid(e) or e.dead:
			continue
		if e.has_method("get_charmed_by_player_index") and e.get_charmed_by_player_index() != -1:
			continue   # un ennemi charmé est de notre côté
		var d = global_position.distance_squared_to(e.global_position)
		if "is_loot" in e and e.is_loot:
			if d < d_butin:
				d_butin = d
				butin = e
		elif e is Boss:
			if d < d_costaud:
				d_costaud = d
				costaud = e
	return butin if butin != null else costaud


# Le même ménage que le jeu avant de changer de cible
func _oublier_cible_actuelle() -> void:
	var ancienne = _parent.current_target
	if ancienne == null or not is_instance_valid(ancienne):
		_parent.current_target = null
		return
	if ancienne.is_connected("died", self, "on_current_target_died"):
		ancienne.disconnect("died", self, "on_current_target_died")
	if ancienne.has_signal("charmed") and ancienne.is_connected("charmed", self, "on_current_target_charmed"):
		ancienne.disconnect("charmed", self, "on_current_target_charmed")
	PetService.remove_target_for_pet(ancienne, _pet_id_hash)
	_parent.current_target = null
