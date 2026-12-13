extends "res://mods-unpacked/Ethinil-Transformations/content/declencheurs/ethtr_declencheur.gd"

# Déclencheur « Mi-vague » : le moment où le chrono passe la moitié de la
# vague (le même minuteur que le Cyborg : HalfWaveTimer dans main.tscn).

func evenement(nom: String, _etat: Dictionary, _contexte: Dictionary) -> bool:
	return nom == "mi_vague"


# De 0 (début de vague) à 1 (moitié de la vague)
func progression(_etat: Dictionary, contexte: Dictionary) -> float:
	if contexte.duree_vague <= 0.0:
		return -1.0
	var ecoule = contexte.duree_vague - contexte.temps_restant
	return clamp(ecoule / (contexte.duree_vague / 2.0), 0.0, 1.0)
