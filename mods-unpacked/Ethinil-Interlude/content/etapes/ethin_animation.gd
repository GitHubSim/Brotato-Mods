extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « ANIMATION » : une suite d'images, jouée sur la CARTE (et pas
#  collée à l'écran comme l'étape Image). S'il y a déjà un objet à cet
#  endroit (la statue à la gemme d'un puzzle…), c'est lui qui s'anime.
#  La dernière image reste en place jusqu'à la fin de l'interlude.
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_animation_noeud.gd")
const OBJET = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_objet_noeud.gd")

# Les images, dans l'ordre. Toutes de la même taille, les pieds au même
# endroit : sinon, le dessin saute d'une image à l'autre.
export(Array, Texture) var images = []
# Durée de chaque image, en secondes
export(float, 0.02, 10.0) var seconds_per_image = 0.2
# Pour en régler certaines à part (la 1re valeur = la 1re image…). 0 ou
# liste plus courte : « Seconds Per Image »
export(Array, float) var custom_seconds = []

# Où : (0, 0) = coin haut gauche de la carte, (1, 1) = bas droite
export(Vector2) var map_point = Vector2(0.5, 0.5)
# Hauteur en pixels, s'il n'y a pas déjà un objet à cet endroit
export(float, 10.0, 1000.0) var height = 200.0
export(AudioStream) var sound = null


func creer_noeud() -> Node:
	return NOEUD.new()
