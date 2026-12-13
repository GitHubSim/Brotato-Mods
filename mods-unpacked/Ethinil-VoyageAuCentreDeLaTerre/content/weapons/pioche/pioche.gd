extends "res://weapons/melee/shovel/shovel.gd"

# =============================================================================
#  Script de la Pioche (posé sur la racine de pioche.tscn)
#
#  La Pioche est une Pelle (elle garde tout son comportement) avec en plus le
#  Filon : tous les « Value » ennemis tués pendant la vague, 1 matériau tombe
#  là où l'ennemi est mort, et il devient une pépite d'or qui vaut 5 matériaux
#  (voir extensions/items/materials/gold.gd).
#
#  Avant, ce code vivait dans une extension de res://weapons/weapon.gd. Mais
#  weapon.gd est une classe « mère » (Weapon -> MeleeWeapon -> ShovelWeapon,
#  toutes avec class_name) : une extension de script installée sur la mère
#  n'atteint pas forcément les classes filles déjà chargées par le jeu. Ici,
#  le script est directement sur la scène de la Pioche : il s'exécute à coup sûr.
# =============================================================================

const EffetFilon = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/effects/effet_filon.gd")
const VACDLT_ATTENTE = "vacdlt_filon_attente"


func on_killed_something(thing_killed: Node, hitbox: Hitbox) -> void:
	# D'abord tout ce que fait la Pelle (et Weapon), dont le compteur de
	# victimes de la vague : _enemies_killed_this_wave_count vient d'augmenter.
	.on_killed_something(thing_killed, hitbox)

	for effect in effects:
		if not effect is EffetFilon:
			continue
		var tous_les = int(effect.value)
		if tous_les <= 0 or _enemies_killed_this_wave_count % tous_les != 0:
			continue
		if not is_instance_valid(thing_killed) or not is_instance_valid(_parent):
			continue
		_vacdlt_noter_filon()
		# _parent est le joueur : on lui demande de faire tomber 1 matériau,
		# comme le jeu le fait pour d'autres effets.
		_parent.emit_signal("wanted_to_spawn_gold", 1, thing_killed.global_position, 50)


# Laisse un mot pour gold.gd : « le prochain matériau qui tombe est un Filon ».
# On note aussi l'image (frame) actuelle, pour qu'un mot trop vieux soit ignoré.
func _vacdlt_noter_filon() -> void:
	var en_attente = 0
	if Engine.has_meta(VACDLT_ATTENTE):
		var ancien = Engine.get_meta(VACDLT_ATTENTE)
		if Engine.get_physics_frames() - ancien[1] <= 2:
			en_attente = ancien[0]
	Engine.set_meta(VACDLT_ATTENTE, [en_attente + 1, Engine.get_physics_frames()])
