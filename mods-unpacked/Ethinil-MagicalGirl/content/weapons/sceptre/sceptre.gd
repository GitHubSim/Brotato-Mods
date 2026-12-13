extends "res://weapons/ranged/ranged_weapon.gd"

# =============================================================================
#  Script du Sceptre (posé sur la racine de chaque scène sceptre_X.tscn)
#
#  Le Sceptre est une arme à distance comme la Baguette (même script de base,
#  ranged_weapon.gd). En plus : si SA patate est transformée en magical girl,
#  il tire un FRISBEE lumineux au lieu du projectile normal, qui RICOCHE
#  (« Rebond Frisbee » : 1 ricochet de plus). Le perçage +3, lui, est donné
#  par la transformation de la MG à TOUTES ses armes
#  (magical_girl_forme_stats.tres).
#
#  Comment il sait que la patate est transformée ? À la mi-vague, notre code
#  (extensions/main.gd) colle un « post-it » sur la patate :
#      set_meta("ethinil_transformation", "magical_girl")
#  Le Sceptre lit ce post-it avant chaque tir. Une Mage qui trouve le Sceptre
#  en boutique n'a jamais ce post-it : elle tire toujours le projectile normal.
#  Le jeu recrée la scène de combat à chaque vague : le post-it disparaît tout
#  seul à la vague suivante.
# =============================================================================

const POST_IT = "ethinil_transformation"

# Scène du frisbee (mg_frisbee.tscn)
export(PackedScene) var scene_frisbee = null
# Couleur du frisbee pour CE tier (T1 lilas, T2 jaune, T3 orange, T4 rose)
export(Color) var couleur_frisbee = Color(0.85, 0.75, 1.0, 1.0)
# Ricochets du frisbee EN PLUS de ceux de l'arme (le jeu fait d'abord les
# ricochets, puis le perçage)
export(int) var rebond_frisbee = 1
# Transformations qui déclenchent le frisbee (nom posé sur le post-it)
export(Array, String) var transformations_acceptees = ["magical_girl"]


func shoot() -> void:
	if not _ethmg_frisbee_actif():
		.shoot()
		return

	# On change le projectile et les ricochets juste le temps du tir, puis on
	# remet tout comme avant. current_stats est propre à CETTE arme (le jeu la
	# recalcule pour chaque arme), donc on ne touche à rien d'autre. Le
	# projectile recopie ses ricochets au moment où il part
	# (player_projectile.gd : _bounce = _weapon_stats.bounce).
	var scene_normale = current_stats.projectile_scene
	var rebond_normal = current_stats.bounce
	current_stats.projectile_scene = scene_frisbee
	current_stats.bounce = rebond_normal + rebond_frisbee
	.shoot()
	current_stats.projectile_scene = scene_normale
	current_stats.bounce = rebond_normal


# Appelé par le jeu juste après chaque projectile tiré
func on_projectile_shot(projectile: Node2D) -> void:
	if is_instance_valid(projectile) and scene_frisbee != null and projectile.filename == scene_frisbee.resource_path:
		# Teinte du frisbee selon le tier (on garde la transparence choisie
		# dans les options du jeu)
		var alpha = projectile._sprite.modulate.a
		projectile._sprite.modulate = Color(couleur_frisbee.r, couleur_frisbee.g, couleur_frisbee.b, alpha)
		if projectile.has_node("Trainee"):
			var trainee = projectile.get_node("Trainee")
			trainee.modulate = couleur_frisbee
			# Le frisbee sort peut-être de la réserve du jeu (pool) : on
			# efface la traînée de son vol précédent
			trainee.restart()
	.on_projectile_shot(projectile)


func _ethmg_frisbee_actif() -> bool:
	if scene_frisbee == null or not is_instance_valid(_parent):
		return false
	if not _parent.has_meta(POST_IT):
		return false
	return _parent.get_meta(POST_IT) in transformations_acceptees
