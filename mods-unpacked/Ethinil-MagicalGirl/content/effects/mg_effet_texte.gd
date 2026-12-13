extends NullEffect

# =============================================================================
#  Effet « texte seul » : une ligne de description, sans aucun effet en jeu.
#  Sert de titre dans une fiche d'objet (ex. « Fardeau du cristal : » juste
#  avant les malus). Réutilisable pour n'importe quel objet du mod : il suffit
#  de changer Text Key dans l'Inspecteur.
# =============================================================================

const ID = "ethmg_texte"


static func get_id() -> String:
	return ID


func get_text(_player_index: int, _colored: bool = true) -> String:
	return Text.text(text_key.to_upper(), [], [])


func get_args(_player_index: int) -> Array:
	return []


func get_args_tool() -> Array:
	return []
