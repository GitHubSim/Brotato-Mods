extends "res://mods-unpacked/Ethinil-Transformations/content/declencheurs/ethtr_declencheur.gd"

# =============================================================================
#  Déclencheur « Moment de la vague » : se déclenche quand une part de la
#  vague est écoulée (0,5 = à la moitié, comme « Mi-vague »), et peut être
#  AVANCÉ par une stat du joueur.
#
#  « Moment »         : part de la vague (0 = début, 1 = fin). 0,5 = moitié.
#  « Seconds Earlier By Stat » : un « Valeur selon une stat »
#    (ethtr_duree_selon_stat.gd) qui donne le nombre de secondes d'avance.
#    Un nombre NÉGATIF retarde (avec « Allow Negative » coché dans le
#    « Valeur selon une stat », une stat négative donne un retard).
#    Exemple (Magical Girl) : stat_elemental_damage, Value At 0 = 0,
#    Value At 100 = 20, Step = 5  ->  1 s plus tôt par tranche de 5.
#    Vide = jamais avancé (pareil que « Mi-vague » si Moment = 0,5).
#  « Earliest Second » : jamais avant cette seconde de la vague, quelle que
#    soit la stat (évite une transformation dès le départ).
#
#  La stat est lue en continu : si elle monte pendant la vague, le moment
#  avance aussi.
# =============================================================================

export(float, 0.0, 1.0) var moment = 0.5
export(Resource) var seconds_earlier_by_stat = null
export(float) var earliest_second = 5.0


# Une seule fois par vague : on remet le drapeau à zéro au début de chaque vague
func evenement(nom: String, etat: Dictionary, _contexte: Dictionary) -> bool:
	if nom == "debut_vague":
		etat.fait = false
	return false


func a_besoin_du_temps() -> bool:
	return true


func temps(_delta: float, etat: Dictionary, contexte: Dictionary) -> bool:
	if etat.get("fait", false):
		return false
	var ecoule = contexte.duree_vague - contexte.temps_restant
	if ecoule >= cible(contexte):
		etat.fait = true
		return true
	return false


# Seconde de la vague où l'on se déclenche
func cible(contexte: Dictionary) -> float:
	var avance = 0.0
	if seconds_earlier_by_stat != null:
		avance = seconds_earlier_by_stat.valeur(contexte.player_index)
	return max(earliest_second, contexte.duree_vague * moment - avance)


# De 0 (début de vague) à 1 (c'est le moment) : pour l'indicateur
func progression(_etat: Dictionary, contexte: Dictionary) -> float:
	if contexte.duree_vague <= 0.0:
		return -1.0
	var ecoule = contexte.duree_vague - contexte.temps_restant
	return clamp(ecoule / max(cible(contexte), 0.01), 0.0, 1.0)
