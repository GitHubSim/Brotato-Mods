extends NullEffect

# =============================================================================
#  Effet « Texte » (bibliothèque Transformations) : n'a AUCUN effet en jeu,
#  il affiche seulement une ligne dans la description du personnage (ou de
#  l'objet) : la clé de traduction « Text Key » de l'Inspecteur, dans la
#  couleur choisie.
#  Utile pour les titres de section : « Affaibli par une étrange morsure : »
# =============================================================================

# Alpha 0 = couleur normale du jeu
export(Color) var color = Color(1, 1, 1, 0)


static func get_id() -> String:
	return "ethtr_texte"


func get_text(_player_index: int, _colored: bool = true) -> String:
	if text_key == "":
		return ""
	var texte = Text.text(text_key.to_upper(), [], [])
	if color.a <= 0.0 or texte == "":
		return texte
	return "[color=#" + color.to_html(false) + "]" + texte + "[/color]"
