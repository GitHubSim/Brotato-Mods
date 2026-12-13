extends "res://mods-unpacked/Ethinil-Transformations/content/indicateur/ethtr_indicateur.gd"

# =============================================================================
#  Jauge d'âmes de la Faucheuse d'âmes (indicateur MAISON du Berserker).
#
#  Elle hérite de l'indicateur de Transformations : on garde tous ses
#  réglages de placement (« Anchor », « Size », « Gap »…), le masquage hors
#  vague, la coop et le rangement à plusieurs au même endroit. On remplace
#  seulement creer_noeud() : le dessin est fait par notre nœud
#  (ethbk_jauge_ames_noeud.gd), qui ne suit PAS la transformation mais les
#  âmes absorbées par la hache.
#  À poser dans la liste « Indicators » de l'effet Transformation.
# =============================================================================

# Les 3 couches, de bas en haut : la jauge vide, la lave qui monte, le cadre
# (la hache-crâne)
export(Texture) var empty_image = null
export(Texture) var lava_image = null
export(Texture) var frame_image = null
# Où la lave commence et finit dans l'image, en part de sa largeur (0 à 1) :
# la lave ne couvre pas toute l'image (la hache est à gauche)
export(float, 0.0, 1.0) var lava_start = 0.319
export(float, 0.0, 1.0) var lava_end = 0.838
# Le mot posé sur la lave (« REPUE », « INSATIABLE ») : sa zone, en part de
# l'image (gauche, haut, largeur, hauteur)
export(Rect2) var word_area = Rect2(0.319, 0.376, 0.519, 0.239)
export(Font) var word_font = null
export(Color) var word_color = Color(1, 0.95, 0.85, 1)
# Le chiffre dans le rond à droite : ce que la hache-démon prendra à la fin
# de la vague (la morsure : numéro de la vague + la dette des coups
# mortels). Sa zone, en part de l'image (gauche, haut, largeur, hauteur)
export(Rect2) var debt_area = Rect2(0.832, 0.319, 0.133, 0.313)
export(Font) var debt_font = null
export(Color) var debt_color = Color(1, 1, 1, 1)

const NOEUD_AMES = preload("res://mods-unpacked/Ethinil-Berserker/content/characters/berserker/jauge_ames/ethbk_jauge_ames_noeud.gd")


func creer_noeud() -> Control:
	return NOEUD_AMES.new()
