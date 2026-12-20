extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_jouable.gd"

# =============================================================================
#  ÉTAPE « PUZZLE DE LUMIÈRE » (idée d'Ethinil) : un rayon entre dans la
#  salle. Une statue touchée par la lumière la renvoie là où elle REGARDE,
#  à angle droit. Si la lumière lui arrive dans le dos, elle la bloque.
#  S'approcher d'une statue la tourne d'un quart de tour. Certaines se
#  poussent le long d'un rail. Gagné quand la lumière touche la statue à la
#  gemme. Les statues sont solides : on ne les traverse pas.
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_puzzle_lumiere_noeud.gd")
const OBJET = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_objet_noeud.gd")
const IMAGES = "res://mods-unpacked/Ethinil-Interlude/placeholders/"
# Nos images de statue, dans l'ordre de « Statue Images »
const NOMS = ["haut", "haut_droite", "droite", "bas_droite", "bas", "bas_gauche", "gauche", "haut_gauche"]

# D'où vient le rayon, et dans quelle direction
export(Vector2) var light_point = Vector2(0.2, 0.0)
export(int, "Up", "Right", "Down", "Left") var light_direction = 2
export(Color) var light_color = Color(1.0, 0.88, 0.45)

# Les statues (ressources avec le script ethin_statue.gd)
export(Array, Resource) var statues = []
# Coché : les statues qui tournent commencent dans une direction au hasard
# (jamais déjà résolu, et il faut toucher au moins 2 statues)
export(bool) var random_start = true

# La statue à la gemme
export(Vector2) var target_point = Vector2(0.5, 0.75)

# La dalle « recommencer » : rester dessus une seconde remet tout au départ
export(bool) var reset_plate = true
export(Vector2) var reset_point = Vector2(0.5, 0.95)

# Taille des statues, en pixels, et distance à laquelle elles réagissent,
# mesurée depuis le bord de leur hitbox
export(float, 50.0, 600.0) var statue_height = 220.0
export(float, 50.0, 600.0) var target_height = 300.0
export(float, 20.0, 400.0) var radius = 55.0

# Les dessins. Vide = les placeholders fournis avec Interlude (dessins
# volontairement basiques, dossier placeholders/) : mettez les vôtres.
# La statue, en tournant comme une montre à partir du haut (de dos) :
#   8 images : haut, haut-droite, droite, bas-droite, bas, bas-gauche,
#              gauche, haut-gauche (les diagonales servent à la faire pivoter)
#   4 images : haut, droite, bas, gauche (elle tourne d'un coup)
# Toutes de la même taille, le socle au même endroit.
export(Array, Texture) var statue_images = []
export(Texture) var target_off = null
export(Texture) var target_on = null
export(Texture) var reset_image = null
export(Texture) var light_image = null    # la lueur, là où entre le rayon

export(AudioStream) var turn_sound = null


# Chargées ici et pas en haut avec preload : un mod qui fournit ses propres
# dessins n'a pas besoin des nôtres
func dessin(nom: String) -> Texture:
	match nom:
		"off": return target_off if target_off != null else load(IMAGES + "ethin_gemme_eteinte.png")
		"on": return target_on if target_on != null else load(IMAGES + "ethin_gemme_allumee.png")
		"reset": return reset_image if reset_image != null else load(IMAGES + "ethin_dalle.png")
		_: return light_image if light_image != null else load(IMAGES + "ethin_lumiere.png")


# La statue à la gemme est posée en premier (objet 0), puis les autres
func installer(lecteur) -> void:
	_creer(lecteur, target_point, target_height).montrer(dessin("off"))
	for statue in statues:
		orienter(_creer(lecteur, statue.map_point, statue_height), statue.facing)


func _creer(lecteur, point: Vector2, hauteur: float):
	var noeud = OBJET.new()
	noeud.hauteur = hauteur
	noeud.rayon = radius
	# La moitié de la statue, en hauteur et en largeur
	noeud.rendre_solide(hauteur * 0.5)
	lecteur.poser(self, noeud, point)
	return noeud


# direction : Facing (0 à 3). pivote : l'image juste AVANT cette direction,
# pendant qu'elle tourne (avec 4 images : pas d'image entre deux)
func orienter(noeud, direction: int, pivote := false) -> void:
	if statue_images.size() == 4:
		noeud.montrer(statue_images[direction])
		return
	# 8 images : les 4 directions sont aux places 0, 2, 4, 6. La diagonale
	# d'avant est une place plus tôt (+ 7, c'est - 1 quand on compte sur 8)
	var place = direction * 2
	if pivote:
		place = (place + 7) % 8
	if statue_images.size() == 8:
		noeud.montrer(statue_images[place])
	else:
		noeud.montrer(load(IMAGES + "ethin_statue_" + NOMS[place] + ".png"))


func creer_noeud() -> Node:
	return NOEUD.new()
