extends "res://items/global/effect.gd"

# =============================================================================
#  La RÉCOMPENSE d'une quête (mod Ethinil-Quests).
#   - Rewards : des effets ORDINAIRES du jeu (ex. stat_percent_damage 5),
#     donnés une seule fois, quand l'objectif est atteint
#     (ETHQ_SUIVI.accomplir). Pas avant : cet effet-ci a une « Key » vide,
#     le jeu ne l'applique pas quand il donne la quête.
#  La fiche affiche « Récompense : » suivi du texte de chaque effet, ou, si
#  « Text Key » est rempli, cette phrase à la place (plus mystérieux).
# =============================================================================

export(Array, Resource) var rewards = []


static func get_id() -> String:
	return "ethq_recompense"


func get_text(player_index: int, colored: bool = true) -> String:
	# Une phrase à la place de la liste (ex. « La malédiction est levée… ») :
	# les effets de « Rewards » sont quand même donnés
	if text_key != "":
		return tr("ETHQ_RECOMPENSE") + " " + tr(text_key)
	var morceaux = []
	for r in rewards:
		if r == null:
			continue
		if r.key_hash == Keys.empty_hash and r.key != "":
			r._generate_hashes()
		var t = r.get_text(player_index, colored)
		if t != "":
			morceaux.append(t)
	return tr("ETHQ_RECOMPENSE") + " " + PoolStringArray(morceaux).join(", ")


func donner(player_index: int) -> void:
	for r in rewards:
		if r == null:
			continue
		r._generate_hashes()
		# Une stat (Dégâts, PV max…) : comme le jeu en pleine vague, avec le
		# petit « +5 » qui s'affiche sur la patate
		if r.storage_method == StorageMethod.SUM and Utils.is_stat_key(r.key_hash):
			RunData.add_stat(r.key_hash, r.value, player_index)
		else:
			r.apply(player_index)
			RunData._are_player_stats_dirty[player_index] = true
			Utils.reset_stat_cache(player_index)
