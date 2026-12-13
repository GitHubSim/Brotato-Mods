extends "res://items/global/effect.gd"

# =============================================================================
#  Effet « Caché » (bibliothèque Transformations) : un effet du jeu tout à
#  fait normal (Key, Value… dans l'Inspecteur, il agit exactement pareil),
#  mais qui n'écrit RIEN dans la description du perso ou de l'objet.
#
#  Le jeu saute les lignes dont le texte est vide (item_parent_data.gd,
#  get_effects_text) : il suffit donc de renvoyer "" dans get_text().
#  Utile pour un petit bonus secret (ex. la Magical Girl qui trouve plus
#  souvent ses objets favoris en boutique).
#
#  Pas de get_id() à nous : en rechargeant une partie, le jeu le recrée
#  comme un effet normal du jeu, ce qui est très bien (le bonus est le même).
#
#  Unity : une classe dérivée qui surcharge seulement sa méthode d'affichage.
# =============================================================================


func get_text(_player_index: int, _colored: bool = true) -> String:
	return ""
