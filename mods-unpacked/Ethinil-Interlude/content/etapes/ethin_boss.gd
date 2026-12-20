extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_jouable.gd"

# =============================================================================
#  ÉTAPE « BOSS » : un boss apparaît, et l'interlude continue quand il est
#  mort. Si les joueurs meurent, c'est la fin de la partie, comme dans une
#  vague normale. « Réessayer la vague » reprend au début du boss.
#  On ne peut pas la passer, et on a toujours ses armes : « Can Skip » et
#  « Allow Weapons » sont ignorés.
# =============================================================================

const OBJET = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_objet_noeud.gd")
const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_boss_noeud.gd")

# La scène d'une élite ou d'un boss (.tscn), du jeu ou d'un mod. Dans le jeu :
# entities/units/enemies/<zone>/elites et bosses. Vide = une élite au hasard
# parmi celles de la carte.
export(PackedScene) var boss_scene = null
# Où il apparaît : (0, 0) = coin haut gauche de la carte, (1, 1) = bas droite
export(Vector2) var map_point = Vector2(0.5, 0.25)
# Le jeu calcule ses PV et ses dégâts d'après le NUMÉRO DE LA VAGUE, le Danger
# et le nombre de joueurs (pas d'après le niveau du personnage). Les élites
# du jeu n'arrivent qu'à la vague 11 : avant, elles sont très faibles, il
# faut monter ces deux pourcentages.
export(int, 1, 5000) var health_percent = 100
# Quand il touche le joueur (contact, charge). Ses projectiles ne changent pas.
export(int, 1, 2000) var contact_damage_percent = 100
# Son apparence (vide = celle du jeu) et sa hauteur en pixels. Ses attaques
# et la taille de sa hitbox ne changent pas.
export(Texture) var look = null
export(float, 20.0, 800.0) var look_height = 200.0
# S'il y a un objet à cet endroit (la statue qui vient de s'éveiller), il
# laisse sa place au boss à l'instant où celui-ci apparaît. Ce qu'il laisse
# derrière lui, ex. un socle vide (image au même cadre que l'objet ; vide =
# rien)
export(Texture) var leftover_image = null
# Décoché : pas de caisse ni de fruit (les matériaux tombent quand même)
export(bool) var drop_crate = true
# Ce qu'il lâche en plus, ex. une gemme (ressource ethin_objet.gd ; « Map
# Point » est ignoré : ça tombe où il meurt). Pour qu'on puisse le ramasser,
# mettre ensuite une étape « toucher » avec « Include Dropped ».
export(Resource) var dropped_object = null
# Coché : les objets des étapes d'avant (statues, rayon) disparaissent.
# Décoché : ils restent, et servent d'abris.
export(bool) var clear_map = true


func peut_passer() -> bool:
	return false


func veut_armes() -> bool:
	return true


func creer_noeud() -> Node:
	return NOEUD.new()
