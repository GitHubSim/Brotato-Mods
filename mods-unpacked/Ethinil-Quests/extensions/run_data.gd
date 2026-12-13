extends "res://singletons/run_data.gd"

# =============================================================================
#  « Recommencer » (mod Ethinil-Quests) : le jeu reconstruit les patates
#  depuis zéro (reset(true)) : persos, armes choisies, puis les objets et
#  armes « Commence avec… » (add_starting_items_and_weapons). On redonne la
#  quête choisie JUSTE AVANT ce dernier appel : une quête peut imposer une
#  arme de départ (ex. la hache-démon), le jeu doit la voir.
#  Nouvelle partie (reset sans restart) : on oublie tout.
#  Fonctions ORDINAIRES : on appelle la version du jeu avec le point.
# =============================================================================

const ETHQ_SUIVI_RD = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_suivi.gd")

var ethq_redonner = false


func reset(restart: bool = false) -> void:
	ethq_redonner = restart
	.reset(restart)
	if not restart:
		ETHQ_SUIVI_RD.oublier_tout()
	elif ethq_redonner:
		# Le jeu n'est pas passé par add_starting_items_and_weapons
		ethq_redonner = false
		ETHQ_SUIVI_RD.redonner_les_quetes()


func add_starting_items_and_weapons() -> void:
	if ethq_redonner:
		ethq_redonner = false
		ETHQ_SUIVI_RD.redonner_les_quetes()
	.add_starting_items_and_weapons()
