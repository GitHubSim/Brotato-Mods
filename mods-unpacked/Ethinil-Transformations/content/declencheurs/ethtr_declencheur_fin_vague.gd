extends "res://mods-unpacked/Ethinil-Transformations/content/declencheurs/ethtr_declencheur.gd"

# Déclencheur « Fin de vague » : le chrono arrive à 0.
# Surtout utile comme RETOUR à la normale (« transformé jusqu'à la fin de la
# vague »). Comme déclencheur de transformation, il tomberait toujours dans la
# marge de fin de vague : la transformation serait reportée au début de la
# vague suivante.

func evenement(nom: String, _etat: Dictionary, _contexte: Dictionary) -> bool:
	return nom == "fin_vague"


# De 0 (début de vague) à 1 (chrono à 0) : sert pour une jauge qui se vide
# pendant la forme.
func progression(_etat: Dictionary, contexte: Dictionary) -> float:
	if contexte.duree_vague <= 0.0:
		return -1.0
	return clamp(1.0 - contexte.temps_restant / contexte.duree_vague, 0.0, 1.0)
