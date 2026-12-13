extends Resource

# =============================================================================
#  Animation de la patate (bibliothèque Transformations) : la BASE.
#
#  Pendant la cinématique, le lecteur confie la patate (son nœud « Animation »,
#  qui contient le corps et tous les calques d'apparence) à cette ressource.
#  Le lecteur remet lui-même rotation, taille, couleur et z_index d'origine à
#  la fin : une animation n'a pas à s'en soucier.
#
#  Familles : les tweens (ethtr_animation_tweens.gd) et l'image par image
#  (ethtr_animation_images.gd). Un moddeur peut écrire la sienne :
#      extends "res://mods-unpacked/Ethinil-Transformations/content/animations/ethtr_animation.gd"
# =============================================================================


# Appelé une fois au début de la cinématique, pour chaque patate.
# tween : un Tween déjà prêt, que le lecteur démarre juste après.
func preparer(_anim: Node2D, _tween: Tween, _ctx: Dictionary) -> void:
	pass


# Appelé à chaque image (u de 0 à 1), si on a besoin d'autre chose qu'un Tween
func mettre_a_jour(_anim: Node2D, _u: float, _ctx: Dictionary) -> void:
	pass


# Appelé une fois à la fin de la cinématique, pour chaque patate : pour
# ranger ce que preparer() a ajouté (ex. un sprite en plus, des calques cachés).
func finir(_anim: Node2D, _ctx: Dictionary) -> void:
	pass
