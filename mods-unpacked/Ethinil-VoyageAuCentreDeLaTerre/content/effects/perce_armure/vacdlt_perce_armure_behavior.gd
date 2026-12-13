extends "res://effect_behaviors/enemy_effect_behavior.gd"

# =============================================================================
#  Comportement d'ennemi « Perce-armure »
#
#  Le jeu permet de greffer des petits « comportements » sur chaque ennemi :
#  ce sont des nœuds rangés sous son nœud EffectBehaviors (c'est comme ça
#  que marchent le charme, les malédictions, les dégâts subis en % …).
#  Chaque ennemi les crée à son apparition, d'après la liste
#  EffectBehaviorService.enemy_effect_behaviors (on s'y ajoute dans mod_main.gd).
#
#  Le jeu appelle ces comportements à deux moments d'un coup reçu :
#    1. on_hurt(hitbox)          : juste AVANT le calcul des dégâts
#    2. on_taken_damage(args)    : juste APRÈS
#  Si le coup vient d'une arme Perce-armure (content/effects/effet_minage.gd),
#  on met l'armure de l'ennemi à 0 en 1, et on la lui rend en 2.
#
#  Pourquoi pas une extension de enemy.gd ? Parce qu'enemy.gd a un
#  « class_name » (Enemy) dont dépendent d'autres scripts (Boss…) : l'étendre
#  casse ces liens (erreur « will never be an instance of Boss »).
# =============================================================================

const EffetPerceArmure = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/effects/effet_minage.gd")

var _armure_retiree: = false
var _armure_avant: = 0


# Ajouté aux ennemis seulement si un joueur possède une arme Perce-armure
# (le jeu repose la question au début de chaque vague).
func should_add_on_spawn() -> bool:
	for player_index in RunData.get_player_count():
		for weapon in RunData.get_player_weapons_ref(player_index):
			for effect in weapon.effects:
				if effect != null and effect.has_method("get_id") and effect.get_id() == EffetPerceArmure.ID:
					return true
	return false


func on_hurt(hitbox: Hitbox) -> void:
	_rendre_armure()  # sécurité : si un coup précédent n'a pas été terminé
	if not EffetPerceArmure.hitbox_perce_armure(hitbox):
		return
	_armure_avant = _parent.current_stats.armor
	_parent.current_stats.armor = 0
	_armure_retiree = true


func on_taken_damage(_args: TakeDamageArgs) -> int:
	_rendre_armure()
	return HitType.NORMAL


func on_death(_die_args: Entity.DieArgs) -> void:
	_rendre_armure()


func _rendre_armure() -> void:
	if _armure_retiree:
		_parent.current_stats.armor = _armure_avant
		_armure_retiree = false
