extends NullEffect

# =============================================================================
#  Effet « Purification » (Cristal stellaire).
#
#  Comme la Transformation, c'est un NullEffect : il ne fait rien tout seul.
#  Il porte les réglages et le texte. Le travail est fait par une scène de
#  « comportement de joueur » (mg_purification_behavior.tscn), sur le modèle
#  de la Lanterne d'Abyssal Terrors : le jeu ajoute cette scène à la patate au
#  début de chaque vague si elle possède cet effet (voir should_add_on_spawn
#  dans mg_purification_behavior.gd).
# =============================================================================

const ID = "ethmg_purification"

# Toutes les X secondes, une onde détruit les projectiles ennemis proches
export(float) var intervalle = 7.0
# ... et plus souvent si la patate porte l'un de ces post-it de transformation
export(float) var intervalle_transformee = 5.0
export(Array, String) var transformations_acceptees = ["magical_girl"]
# Rayon de l'onde, en pixels (la Lanterne : 200)
export(float) var rayon = 350.0


static func get_id() -> String:
	return ID


# Chiffres pris dans les réglages : {0} = intervalle, {1} = intervalle
# transformée (ligne EFFECT_ETHMG_PURIFICATION du CSV)
func get_text(_player_index: int, _colored: bool = true) -> String:
	return Text.text(text_key.to_upper(), [str(intervalle), str(intervalle_transformee)], [])


func get_args(_player_index: int) -> Array:
	return []


func get_args_tool() -> Array:
	return []
