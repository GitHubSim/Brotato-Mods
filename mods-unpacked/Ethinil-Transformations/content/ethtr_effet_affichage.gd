extends Effect

# =============================================================================
#  Effet « Affichage » (bibliothèque Transformations) : s'écrit EXACTEMENT
#  comme un effet de stat du jeu (« +30 Régénération PV », avec ses couleurs
#  et sa traduction), mais ne s'applique PAS.
#
#  Pour décrire ce que donne une transformation avec les phrases du jeu,
#  sans que la stat soit ajoutée en permanence : la vraie modification est
#  faite par un effet de forme (ethtr_forme_stats.gd) au bon moment.
#  Réglages : comme un effet du jeu (Key = la stat, Value = la valeur).
# =============================================================================

static func get_id() -> String:
	return "ethtr_affichage"


func apply(_player_index: int) -> void:
	pass


func unapply(_player_index: int) -> void:
	pass
