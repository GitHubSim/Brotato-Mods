extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « DIALOGUE » : des répliques avec portrait et nom.
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_dialogue_noeud.gd")

# Les répliques (ressources avec le script ethin_replique.gd)
export(Array, Resource) var lines = []
# Vitesse d'écriture, en lettres par seconde (0 = tout d'un coup)
export(float, 0.0, 200.0) var letters_per_second = 45.0
# 0 = on attend que le joueur appuie. Sinon, la réplique suivante arrive
# toute seule, ce nombre de secondes après la fin de l'écriture.
export(float, 0.0, 20.0) var auto_seconds = 0.0


func creer_noeud() -> Node:
	return NOEUD.new()
