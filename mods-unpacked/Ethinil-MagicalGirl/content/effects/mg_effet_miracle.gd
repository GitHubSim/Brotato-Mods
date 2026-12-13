extends NullEffect

# =============================================================================
#  Effet « Miracle stellaire » (Cristal stellaire).
#
#  À la fin de chaque vague, extensions/main.gd cherche cet effet dans les
#  objets du joueur, lit combien de PV il a soignés pendant la vague (le jeu
#  le compte déjà : _total_healed_this_wave dans player.gd) et lui donne des
#  PV max PERMANENTS avec RunData.add_stat, la même fonction que le jeu
#  utilise pour les bonus de stats définitifs.
# =============================================================================

const ID = "ethmg_miracle"

export(int) var pv_par_tranche = 2     # PV max gagnés...
export(int) var tranche_soins = 50     # ... par tranche de X PV soignés
export(int) var max_par_vague = 6      # plafond par vague


static func get_id() -> String:
	return ID


# Combien de PV max gagner pour un total de soins donné
func calculer_gain(pv_soignes: int) -> int:
	if tranche_soins <= 0:
		return 0
	var tranches = int(pv_soignes / tranche_soins)
	return int(min(tranches * pv_par_tranche, max_par_vague))


func get_text(_player_index: int, _colored: bool = true) -> String:
	return Text.text(text_key.to_upper(), [], [])


func get_args(_player_index: int) -> Array:
	return []


func get_args_tool() -> Array:
	return []
