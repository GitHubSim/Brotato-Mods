extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « MARCHE » : le personnage avance tout seul jusqu'à un point de la
#  carte (ex. vers un objet posé par une étape « toucher »), comme dans une
#  cinématique. Le jeu n'est pas figé (sinon personne ne bouge), mais la
#  vague attend toujours.
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_marche_noeud.gd")

# (0, 0) = coin haut gauche de la carte, (1, 1) = bas droite
export(Vector2) var map_point = Vector2(0.5, 0.5)
# Il s'arrête à cette distance du point, en pixels (0 = dessus)
export(float, 0.0, 600.0) var stop_distance = 0.0
# Coché : seulement le joueur qui parle (voir joueur_qui_parle() dans
# ethin_interlude.gd). Décoché : tous les joueurs.
export(bool) var only_speaker = true
# Au pire (un obstacle sur le chemin), l'étape finit au bout de ce temps
export(float, 0.5, 30.0) var max_seconds = 6.0
# 1 = sa vitesse normale, 0.5 = deux fois plus lent (une marche hésitante)
export(float, 0.1, 2.0) var speed_factor = 1.0
# 0 : la caméra ne change pas. Sinon, elle suit le marcheur (le 1er, en
# coop) avec ce zoom : 1 = normal, 2 = deux fois plus près. Elle continue
# de le suivre après l'étape, jusqu'au prochain mouvement de caméra.
export(float, 0.0, 4.0) var camera_zoom = 0.0
# Temps pour arriver à ce zoom (0 = d'un coup, ex. sous un fondu au noir)
export(float, 0.0, 5.0) var camera_seconds = 0.0


func veut_figer() -> bool:
	return false


func creer_noeud() -> Node:
	return NOEUD.new()
