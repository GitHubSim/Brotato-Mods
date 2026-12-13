extends "res://mods-unpacked/Ethinil-Transformations/content/formes/ethtr_forme.gd"

# =============================================================================
#  Effet de forme « Brouillard » : pendant la forme, le vrai brouillard de
#  guerre du jeu (celui des vagues « brouillard ») recouvre l'arène.
#
#  Le brouillard est commun à tout l'écran : en coop, il reste tant qu'au
#  moins un joueur transformé le demande (le moteur compte les demandes).
#  Pendant une vraie vague de brouillard, on ne touche à rien.
#
#  BROUILLARD PERMANENT (case « Strength Before Form ») : une liste
#  d'épaisseurs pour AVANT la forme, une par cran du « Trigger » (ex. la
#  lune du Loup-garou : 4 crans = 4 épaisseurs). Le brouillard est alors
#  là toute la vague, comme pour l'Homme des cavernes : c'est le vrai
#  brouillard du jeu, donc tout ce qui l'éclaire (stat Visibilité, feux,
#  structures, explosions, Lampe frontale…) marche aussi. Il s'éclaircit
#  doucement à chaque cran rempli, et pendant la forme il prend « Fog
#  Strength Wave ». Liste vide = pas de brouillard hors de la forme.
#
#  Le travail est fait par l'extension extensions/fog_viewport.gd.
# =============================================================================

# Épaisseur : celle du brouillard de cette vague du jeu (1 = le plus léger,
# 20 = le plus épais ; en vague 1, on voit le plus loin).
export(int, 1, 20) var fog_strength_wave = 1
# Brouillard permanent : épaisseur (1 à 20, comme au-dessus) pour 0, 1, 2…
# crans remplis du « Trigger ». Mettre autant de valeurs que de crans.
export(Array, int) var strength_before_form = []


func appliquer(_player_index: int, joueur) -> void:
	var brouillard = _brouillard(joueur)
	if brouillard != null:
		brouillard.ethtr_fog_on(fog_strength_wave)


func retirer(_player_index: int, joueur) -> void:
	var brouillard = _brouillard(joueur)
	if brouillard != null:
		brouillard.ethtr_fog_off()


# Le Viewport du brouillard, dans la scène de combat (il peut avoir été
# supprimé par le jeu si aucun personnage n'en a besoin)
static func _brouillard(joueur):
	if joueur == null or not is_instance_valid(joueur) or not joueur.is_inside_tree():
		return null
	var main = joueur.get_tree().current_scene
	if main == null or not "_fog_viewport" in main:
		return null
	var f = main._fog_viewport
	if f == null or not is_instance_valid(f) or not f.has_method("ethtr_fog_on"):
		return null
	return f
