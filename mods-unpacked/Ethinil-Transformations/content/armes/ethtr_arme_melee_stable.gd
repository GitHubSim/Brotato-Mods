extends "res://weapons/melee/melee_weapon.gd"

# =============================================================================
#  Arme de mêlée « stable » (bibliothèque Transformations) : à mettre comme
#  script du nœud racine d'une arme de mêlée, à la place de melee_weapon.gd.
#
#  La règle du jeu (weapon.gd) : à chaque image, l'image de l'arme est
#  retournée à la verticale (flip_v) quand l'arme vise vers la gauche, pour
#  ne pas être à l'envers. Pendant un coup en balayage (sweep), l'arme tourne
#  beaucoup : elle passe d'un côté à l'autre et se retourne EN PLEIN COUP.
#  Pour une image symétrique (une épée) ça ne se voit pas ; pour une image
#  qui a un « sens » (une griffe, une main), on la voit changer de sens.
#
#  Ici : pendant un coup, on garde le sens choisi au début du coup.
#  (update_sprite_flipv est une fonction ordinaire : on appelle la version
#  du jeu avec le point quand on ne tape pas.)
# =============================================================================


func update_sprite_flipv() -> void:
	if _is_shooting:
		return
	.update_sprite_flipv()
