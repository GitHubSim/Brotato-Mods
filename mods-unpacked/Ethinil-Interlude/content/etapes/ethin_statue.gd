extends Resource

# UNE STATUE du puzzle de lumière (ethin_puzzle_lumiere.gd)

# Dans le sens des aiguilles d'une montre : un quart de tour = le suivant
enum Facing { UP, RIGHT, DOWN, LEFT }

# (0, 0) = coin haut gauche de la carte, (1, 1) = bas droite.
# La lumière va tout droit : pour qu'une statue en éclaire une autre, elles
# doivent avoir le même x ou le même y.
export(Vector2) var map_point = Vector2(0.5, 0.5)
# Où elle regarde au début, donc où son bouclier envoie la lumière
export(Facing) var facing = Facing.DOWN
# Coché : s'approcher la tourne d'un quart de tour
export(bool) var can_turn = true
# Coché : on peut la pousser, sur un rail droit entre Map Point et Push To.
# (Les deux cases cochées : elle tournera aussi quand on viendra la pousser.)
export(bool) var can_push = false
export(Vector2) var push_to = Vector2(0.5, 0.5)
