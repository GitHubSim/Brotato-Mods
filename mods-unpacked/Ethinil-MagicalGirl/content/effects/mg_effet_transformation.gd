extends "res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_transformation.gd"

# =============================================================================
#  Effet « Transformation » de la Magical Girl.
#
#  Il HÉRITE de l'effet de la bibliothèque Transformations : il en reçoit
#  toutes les cases de l'Inspecteur (nom, chrono, déclencheur, retour,
#  cinématique, visages) et le moteur s'occupe du « quand » et du
#  « comment ». Ce script n'ajoute que ce qui est propre à la MG :
#  l'inversion des malus civils en bonus.
#
#  Avant (mod sans dépendance), tout était ici et dans extensions/main.gd.
# =============================================================================

# Les malus de la forme civile, en valeurs FIXES : deux listes par paires, la
# 1re stat reçoit la 1re valeur. À la transformation, chaque malus devient un
# bonus de même valeur (on ajoute 2 x la valeur : -3 -> +3), jusqu'au retour.
# Pas la Vitesse ni la Récolte (choix d'Ethinil), ni la mêlée / distance /
# ingénierie (inutiles : leurs gains sont à -100 % / -50 %).
# Les stats en % se comptent en points de % : -20 = -20 %.
export(Array, String) var stats_malus = [
	"stat_max_hp", "stat_hp_regeneration", "stat_lifesteal", "stat_percent_damage",
	"stat_elemental_damage", "stat_attack_speed", "stat_crit_chance", "stat_range",
	"stat_armor", "stat_dodge", "stat_luck"]
export(Array, int) var valeurs_malus = [3, 3, 3, 20, 2, 20, 5, 30, 3, 10, 10]


# Identifiant pour recréer l'effet en rechargeant une partie (inchangé)
static func get_id() -> String:
	return "ethmg_transformation"


# Malus civil : appliqué quand on reçoit l'effet (choix du perso), retiré si
# on le perd.
func apply(player_index: int) -> void:
	_changer(player_index, -1)


func unapply(player_index: int) -> void:
	_changer(player_index, 1)


# Appelés par le MOTEUR de Transformations (plus par notre main.gd)
func transformer(player_index: int) -> void:
	_changer(player_index, 2)


func detransformer(player_index: int) -> void:
	_changer(player_index, -2)


# sens = -1 : malus civil ; +2 : transformation ; -2 : fin de transformation
func _changer(player_index: int, sens: int) -> void:
	var effects = RunData.get_player_effects(player_index)
	for i in min(stats_malus.size(), valeurs_malus.size()):
		var h = Keys.generate_hash(stats_malus[i])
		if effects.has(h):
			effects[h] += sens * valeurs_malus[i]
	Utils.reset_stat_cache(player_index)
	# Prévient le jeu que les stats ont changé (il recalcule PV max, armes…)
	RunData._are_player_stats_dirty[player_index] = true
