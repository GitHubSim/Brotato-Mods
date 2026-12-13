extends Resource

# =============================================================================
#  Déclencheur (bibliothèque Transformations) : la BASE de la famille.
#
#  Un déclencheur répond à une seule question : « est-ce le moment ? ».
#  Le même type de .tres sert dans deux cases de l'effet Transformation :
#    - « Trigger » : est-ce le moment de se TRANSFORMER ?
#    - « Return Trigger »      : est-ce le moment de redevenir NORMAL ?
#
#  Ce script ne déclenche jamais rien : il sert de modèle. Les déclencheurs
#  fournis (mi-vague, fin de vague…) en héritent et remplacent les fonctions
#  utiles. Un moddeur peut faire pareil dans SON mod :
#      extends "res://mods-unpacked/Ethinil-Transformations/content/declencheurs/ethtr_declencheur.gd"
#
#  IMPORTANT : un .tres est PARTAGÉ (deux joueurs en coop avec le même perso
#  utilisent le même fichier). Un déclencheur ne doit donc rien garder dans
#  ses propres variables : tout ce qu'il veut retenir (une jauge, un compteur)
#  va dans « etat », un dictionnaire que le moteur garde pour CHAQUE joueur,
#  d'une vague à l'autre pendant toute la partie.
#
#  « contexte » : un dictionnaire d'infos fournies par le moteur :
#    main (la scène de combat), player_index, joueur (le nœud Player),
#    vague (numéro), temps_restant (secondes), duree_vague (secondes),
#    transforme (bool : la patate est-elle transformée en ce moment ?)
# =============================================================================


# Le moteur prévient de ces événements :
#   "debut_vague", "mi_vague", "fin_vague",
#   "transformation" (on vient de se transformer),
#   "retour" (on vient de redevenir normal)
# Répondre true = « c'est le moment ! »
func evenement(_nom: String, _etat: Dictionary, _contexte: Dictionary) -> bool:
	return false


# true = le moteur appelle temps() à chaque image pendant la vague (utile
# pour une jauge qui se remplit avec le temps). false = jamais (plus léger).
func a_besoin_du_temps() -> bool:
	return false


# Appelé à chaque image (hors pause) si a_besoin_du_temps() vaut true.
# delta = secondes écoulées depuis l'image précédente.
func temps(_delta: float, _etat: Dictionary, _contexte: Dictionary) -> bool:
	return false


# Appelé à chaque image PENDANT la forme (patate transformée, sans paliers),
# pour le « Trigger » seulement : le moteur ne lui demande plus « est-ce le
# moment ? », mais il peut continuer d'avancer en coulisse (ex. la lune du
# Loup-garou, voir « Fill While Transformed » de la jauge de temps).
# Ne rien faire par défaut = jauge gelée pendant la forme.
func temps_pendant_forme(_delta: float, _etat: Dictionary, _contexte: Dictionary) -> void:
	pass


# Même idée pour un ÉVÉNEMENT pendant la forme (ex. « arbre » : un arbre
# abattu par une patate transformée). Seulement pour le « Trigger », sans
# paliers. Ne rien faire par défaut = l'événement est ignoré pendant la forme.
func evenement_pendant_forme(_nom: String, _etat: Dictionary, _contexte: Dictionary) -> void:
	pass


# Pour l'indicateur (content/indicateur/) : de 0 (loin) à 1 (c'est le
# moment). -1 = ce déclencheur n'a pas de progression à afficher.
# Utilisé dans les deux cases : pour « Trigger », 1 = on va se
# transformer ; pour « Return Trigger », 1 = on va redevenir normal.
func progression(_etat: Dictionary, _contexte: Dictionary) -> float:
	return -1.0


# Pour l'indicateur : true = « attention, quelque chose gêne la jauge »
# (ex. Concentration trop près d'un mur). L'indicateur peut le montrer
# (mode SEGMENTS : « Alert Image » qui clignote). false par défaut.
func alerte(_etat: Dictionary, _contexte: Dictionary) -> bool:
	return false


# Pour l'aura : true = « la jauge est en train de se remplir » (ex.
# Concentration : immobile et pas encore pleine). false par défaut.
func en_charge(_etat: Dictionary, _contexte: Dictionary) -> bool:
	return false
