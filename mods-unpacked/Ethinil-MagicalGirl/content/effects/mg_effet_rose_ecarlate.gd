extends NullEffect

# =============================================================================
#  Effet « Rose Écarlate » : se place dans les Effects du personnage.
#
#  Comme la Transformation de la Magical Girl, c'est un NullEffect : il ne fait
#  rien tout seul, il porte les réglages (modifiables dans l'Inspecteur) et le
#  texte de la 1re ligne (Riposte écarlate). Le travail est fait par :
#    - mg_rose_ecarlate_behavior.gd (comportement de joueur, comme la
#      Purification) : Riposte écarlate + Pas de danse, à chaque esquive ;
#    - extensions/main.gd : Coup de grâce (charme sur coup critique).
#  « Coquet » n'a pas de code : c'est une astuce d'apparences dans la fiche.
# =============================================================================

const ID = "ethmg_rose_ecarlate"

# Riposte écarlate : la rose lancée à chaque esquive (dégâts, scaling,
# projectile… comme une petite arme, voir rose_ecarlate_riposte_stats.tres)
export(Resource) var stats_riposte = null

# Pas de danse : +X % de vitesse pendant Y secondes après une esquive
export(int) var vitesse_bonus = 10
export(float) var vitesse_duree = 2.0

# Coup de grâce : chance (en %) de charmer l'ennemi sur un coup critique
export(int) var charme_critique = 10


static func get_id() -> String:
	return ID


func get_text(_player_index: int, _colored: bool = true) -> String:
	return Text.text(text_key.to_upper(), [], [])


func get_args(_player_index: int) -> Array:
	return []


func get_args_tool() -> Array:
	return []
