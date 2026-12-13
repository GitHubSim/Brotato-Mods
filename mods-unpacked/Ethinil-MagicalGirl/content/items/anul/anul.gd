extends "res://entities/units/pet/ratzilla/ratzilla.gd"

# =============================================================================
#  Anul, la chatte porte-bonheur (familier de l'objet Anul).
#
#  Elle se bat exactement comme le Ratzilla du jeu (un coup de griffe au corps
#  à corps à chaque recharge) : on HÉRITE donc de son script. « extends » avec
#  un chemin = on reprend tout ratzilla.gd et on ne réécrit que ce qui change.
#
#  Ce qui change :
#    - sa scène (anul.tscn) : son dessin à la place de celui du rat ;
#    - sa façon de choisir sa cible (mg_anul_cible.gd) ;
#    - ses dégâts (anul_weapon_stats.tres : niveau + élémentaire) ;
#    - ici : on ne compte pas ses dégâts dans le compteur du Ratzilla.
# =============================================================================


# Le rat ajoute ses dégâts au compteur de l'objet Ratzilla (écran de fin de
# partie). Anul n'a pas de compteur : on garde seulement le vol de vie.
func _on_Hitbox_hit_something(_thing_hit, _damage_dealt):
	RunData.manage_life_steal(_current_weapon_stats, player_index)
