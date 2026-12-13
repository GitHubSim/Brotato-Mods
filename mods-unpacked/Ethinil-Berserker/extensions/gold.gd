extends "res://items/materials/gold.gd"

# =============================================================================
#  Matériaux ramassables. Le jeu les teinte en vert (modulate dans
#  gold.tscn, sur une image grise). Avec un Berserker dans la partie, ils
#  deviennent ROUGE SANG : tous en solo, et en coop une part selon le
#  nombre de joueurs (1 Berserker à 2 joueurs = 1 matériau sur 2 ; à 4 =
#  1 sur 4), tirée au hasard pour chaque matériau (ethbk_commun.gd).
#  reset() est appelée à la création et à chaque réutilisation (le jeu
#  recycle ses matériaux) : on repasse après le jeu à chaque fois, et on
#  retire au sort à chaque fois.
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
const ETHBK_ROUGE_SANG = Color(1.0, 0.24, 0.26)   # comme les éclats de l'arbre

var ethbk_couleur_jeu = null


func reset() -> void:
	.reset()
	if ethbk_couleur_jeu == null:
		ethbk_couleur_jeu = modulate
	modulate = ETHBK_ROUGE_SANG if ETHBK_COMMUN.tirer_ambiance() else ethbk_couleur_jeu
