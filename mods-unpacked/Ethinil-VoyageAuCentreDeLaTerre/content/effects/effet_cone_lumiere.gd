extends NullEffect

# =============================================================================
#  Effet « Cône de lumière » : se place dans les Effects d'un objet.
#
#  Pendant les vagues de brouillard, le joueur qui le porte voit un cône de
#  lumière devant lui, tourné dans la direction où il se déplace.
#    - Value        : longueur du cône, en % du rayon de vision du joueur
#                     (250 = deux fois et demie le rayon du cercle de base)
#    - Angle Degres : ouverture du cône
#  La Lampe frontale est unique (Max Nb = 1) : un seul cône par joueur.
#
#  C'est l'extension de fog_viewport.gd (extensions/visual_effects/) qui
#  dessine le cône ; ce script ne fait que porter les réglages et le texte.
# =============================================================================

const ID = "vacdlt_cone_lumiere"

export (int, 10, 180) var angle_degres = 60


static func get_id() -> String:
	return ID


func get_args(_player_index: int) -> Array:
	return [str(value)]


func get_args_tool() -> Array:
	return [str(value)]


# Comme le Feu de camp : on ne parle du brouillard qu'à partir de la
# difficulté 6, la seule où il existe... sauf si un joueur vit dans un
# brouillard permanent (l'Homme des cavernes). Même règle que effect.gd.
# Un texte vide = ligne masquée.
func get_text(player_index: int, colored: bool = true) -> String:
	if RunData.current_difficulty < 6 and not RunData.get_players_effect_bool(Keys.fog_of_war_permanent_hash):
		return ""
	return .get_text(player_index, colored)


func serialize() -> Dictionary:
	var serialized = .serialize()
	serialized.angle_degres = angle_degres
	return serialized


func deserialize_and_merge(serialized: Dictionary) -> void:
	.deserialize_and_merge(serialized)
	if serialized.has("angle_degres"):
		angle_degres = int(serialized.angle_degres)
