extends "res://global/effects_manager.gd"

# =============================================================================
#  Gestionnaire d'effets visuels du jeu, pour le Berserker.
#
#  Quand on ramasse un matériau, le jeu fait jaillir 6 petites boules VERTES
#  (particles/pickup_gold_particles.tscn). Pour nos matériaux ROUGE SANG
#  (extensions/gold.gd), on joue à la place une copie rouge de cette scène
#  (content/ramassage/ethbk_ramassage_rouge.tscn : seule la case Color
#  change). Un matériau resté vert (coop) garde ses boules vertes.
# =============================================================================

const ETHBK_RAMASSAGE_ROUGE = preload("res://mods-unpacked/Ethinil-Berserker/content/ramassage/ethbk_ramassage_rouge.tscn")
# La couleur des matériaux rouge sang (ETHBK_ROUGE_SANG dans extensions/gold.gd)
const ETHBK_ROUGE_SANG = Color(1.0, 0.24, 0.26)


func on_gold_picked_up(gold: Gold, player_index: int) -> void:
	if ethbk_est_rouge(gold):
		if not _cleaning_up and ProgressData.settings.visual_effects:
			# play() du jeu : réutilise les effets déjà créés (réserve), comme
			# pour les boules vertes
			play(ETHBK_RAMASSAGE_ROUGE, gold.global_position, Vector2.ZERO)
		return
	.on_gold_picked_up(gold, player_index)


# Un matériau rouge sang : extensions/gold.gd lui a donné sa couleur
func ethbk_est_rouge(gold) -> bool:
	if not is_instance_valid(gold) or not ("ethbk_couleur_jeu" in gold):
		return false
	return gold.modulate.is_equal_approx(ETHBK_ROUGE_SANG)
