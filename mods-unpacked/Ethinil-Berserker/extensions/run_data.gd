extends "res://singletons/run_data.gd"

# =============================================================================
#  RunData (les données de la partie), pour le Berserker.
#
#  add_weapon : quand la hache-démon entre dans l'inventaire (au départ, ou
#  à chaque évolution), on ajuste d'abord son prêt caché pour qu'il annule
#  EXACTEMENT le malus de PV Max de la classe Légendaire (voir
#  ethbk_evolution.gd, avec_pret_exact). Le reste est la fonction du jeu.
# =============================================================================

const ETHBK_EVOLUTION_RD = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")


func add_weapon(weapon: WeaponData, player_index: int, is_selection: bool = false) -> WeaponData:
	if ETHBK_EVOLUTION_RD.est_hache(weapon):
		weapon = ETHBK_EVOLUTION_RD.avec_pret_exact(weapon)
	return .add_weapon(weapon, player_index, is_selection)
