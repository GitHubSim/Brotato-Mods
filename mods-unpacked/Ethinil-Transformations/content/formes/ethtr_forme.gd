extends Resource

# =============================================================================
#  Effet de forme (bibliothèque Transformations) : la BASE de la famille.
#
#  Un effet de forme décrit ce qui CHANGE quand la patate se transforme :
#  des stats, ses armes, etc. L'effet Transformation en a une liste
#  (case « Form Effects » dans l'Inspecteur) ; le moteur les applique toutes
#  à la transformation et les retire toutes au retour à la normale.
#
#  Quatre moments :
#    permanent_appliquer / permanent_retirer : quand le perso reçoit / perd
#      l'effet (choix du perso en début de partie). Pour ce qui vaut quand il
#      n'est PAS transformé (ex. un malus permanent).
#    appliquer / retirer : à la transformation / au retour à la normale
#      (et toujours en quittant la vague, par sécurité).
#
#  Fournis : ethtr_forme_stats.gd (stats) et ethtr_forme_fusion.gd (armes).
#  Un moddeur peut écrire le sien :
#      extends "res://mods-unpacked/Ethinil-Transformations/content/formes/ethtr_forme.gd"
#
#  Le .tres est PARTAGÉ entre les joueurs : ce qu'il faut retenir pendant la
#  forme se range sur le nœud du joueur (set_meta), pas dans la ressource.
# =============================================================================


func permanent_appliquer(_player_index: int) -> void:
	pass


func permanent_retirer(_player_index: int) -> void:
	pass


# joueur = le nœud Player (peut être null si la patate a disparu)
func appliquer(_player_index: int, _joueur) -> void:
	pass


func retirer(_player_index: int, _joueur) -> void:
	pass


# Paliers gardés d'une vague à l'autre (Keep Between Waves coché) : true =
# cet effet RESTE appliqué pendant la boutique (14/12). Le moteur ne le
# retire pas en quittant la vague et ne le remet pas au début de la
# suivante. Il faut donc que tout ce qu'il change soit rangé dans les
# données SAUVEGARDÉES de la partie (les stats du joueur, par exemple),
# sinon il serait perdu en quittant le jeu en boutique.
# false (par défaut) = retiré en fin de vague, remis à la suivante.
func garde_en_boutique() -> bool:
	return false


# Outil commun : ajoute « sens × valeurs » aux stats du joueur.
# stats et valeurs : deux listes par paires (la 1re stat reçoit la 1re valeur).
# Les stats en % se comptent en points de % (-10 = -10 %).
static func modifier_stats(player_index: int, stats: Array, valeurs: Array, sens: int) -> void:
	var effects = RunData.get_player_effects(player_index)
	for i in min(stats.size(), valeurs.size()):
		var h = Keys.generate_hash(stats[i])
		if effects.has(h):
			effects[h] += sens * valeurs[i]
		else:
			effects[h] = sens * valeurs[i]
	Utils.reset_stat_cache(player_index)
	# Prévient le jeu que les stats ont changé (PV max, armes…)
	RunData._are_player_stats_dirty[player_index] = true
