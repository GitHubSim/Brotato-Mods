extends NullEffect

# =============================================================================
#  Effet « Filon » : se place dans les Effects d'une arme.
#
#  Tous les « Value » ennemis tués par cette arme pendant la vague, un
#  matériau tombe à l'endroit de l'ennemi. Même rythme que les armes
#  éthérées du jeu (qui comptent leurs victimes de la même façon).
#
#  C'est la Pioche (content/weapons/pioche/pioche.gd) qui compte les victimes
#  et fait tomber le matériau, et extensions/items/materials/gold.gd qui en
#  fait une pépite d'or (5 matériaux) ; ce script ne fait que porter le
#  réglage et le texte.
#
#  Malédiction : ici, PLUS PETIT = MIEUX. Dans le fichier .tres, « Effect Sign »
#  est donc réglé sur NEGATIVE : le jeu comprend que la valeur est un
#  inconvénient et la DIVISE quand l'arme est maudite (20 → ~10), au lieu de
#  la multiplier comme un bonus normal.
# =============================================================================

const ID = "vacdlt_filon"


# Identifiant pour recréer l'effet en rechargeant une partie (voir mod_main.gd)
static func get_id() -> String:
	return ID


# Remplit le « {0} » du texte EFFECT_VACDLT_FILON
func get_args(_player_index: int) -> Array:
	return [str(value)]


func get_args_tool() -> Array:
	return [str(value)]


# Effect Sign = NEGATIVE ferait afficher le nombre en rouge (« c'est un
# malus »). On réécrit l'affichage pour qu'il s'affiche en VERT, comme un
# bonus (Sign.POSITIVE = la couleur verte des bonus du jeu).
func get_text(_player_index: int, colored: bool = true) -> String:
	var signs = [Sign.POSITIVE] if colored else []
	return Text.text(text_key.to_upper(), [str(value)], signs)
