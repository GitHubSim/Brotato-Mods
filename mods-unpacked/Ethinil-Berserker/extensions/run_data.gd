extends "res://singletons/run_data.gd"

# =============================================================================
#  RunData (les données de la partie), pour le Berserker.
#
#  add_weapon : quand la hache-démon entre dans l'inventaire (au départ, ou
#  à chaque évolution), on ajuste d'abord son prêt caché pour qu'il annule
#  EXACTEMENT le malus de PV Max de la classe Légendaire (voir
#  ethbk_evolution.gd, avec_pret_exact). Le reste est la fonction du jeu.
#
#  get_stat : le calcul final d'une stat. Si le perso a un effet « Stat
#  figée » (content/ethbk_effet_stat_figee.gd) pour cette stat, on renvoie
#  la valeur figée au lieu du calcul du jeu : les objets ne comptent plus.
#
#  get_stat_gain : le multiplicateur des modifications d'une stat. On y
#  ajoute les effets « Gain par vague » (content/ethbk_effet_gain_par_vague.gd).
#
#  get_stat ajoute aussi les effets « Stat par vague » (content/
#  ethbk_effet_stat_par_vague.gd), multipliés par le gain de la stat.
#
#  update_sets : le calcul des classes d'armes. Les effets « Classe ajoutée »
#  (content/ethbk_effet_classe_ajoutee.gd) ajoutent leur classe aux armes du
#  perso le temps du calcul, puis on la retire.
# =============================================================================

const ETHBK_EVOLUTION_RD = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const ETHBK_STAT_FIGEE_RD = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_effet_stat_figee.gd")
const ETHBK_GAIN_PAR_VAGUE_RD = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_effet_gain_par_vague.gd")
const ETHBK_STAT_PAR_VAGUE_RD = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_effet_stat_par_vague.gd")
const ETHBK_CLASSE_AJOUTEE_RD = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_effet_classe_ajoutee.gd")


func add_weapon(weapon: WeaponData, player_index: int, is_selection: bool = false) -> WeaponData:
	if ETHBK_EVOLUTION_RD.est_hache(weapon):
		weapon = ETHBK_EVOLUTION_RD.avec_pret_exact(weapon)
	return .add_weapon(weapon, player_index, is_selection)


func get_stat(stat_hash: int, player_index: int) -> float:
	var figee = ethbk_stat_figee(stat_hash, player_index)
	if figee != null:
		return figee.valeur(player_index)
	var valeur = .get_stat(stat_hash, player_index)
	for effet in ethbk_effets_perso(player_index):
		if effet is ETHBK_STAT_PAR_VAGUE_RD and Keys.generate_hash(effet.stat_vague) == stat_hash:
			valeur += effet.bonus_actuel() * get_stat_gain(stat_hash, player_index)
	return valeur


func update_sets(player_index: int) -> void:
	# On ajoute la classe aux armes qui ne l'ont pas, en notant chaque ajout
	var ajouts = []
	for arme in get_player_weapons(player_index):
		ajouts += ethbk_ajouter_classes(arme, player_index)
	# Le jeu compte les classes et applique leurs bonus
	.update_sets(player_index)
	# On remet les fiches des armes comme avant
	ethbk_retirer_classes(ajouts)


# Ajoute à cette arme les classes des effets « Classe ajoutée » du perso.
# Renvoie la liste des ajouts, à passer ensuite à ethbk_retirer_classes.
# Sert aussi à l'affichage : extensions/item_description.gd et
# extensions/synergy_container.gd.
func ethbk_ajouter_classes(arme, player_index: int) -> Array:
	var ajouts = []
	for effet in ethbk_effets_perso(player_index):
		if effet is ETHBK_CLASSE_AJOUTEE_RD and effet.classe != null:
			if not ethbk_a_la_classe(arme, effet.classe):
				arme.sets.push_back(effet.classe)
				ajouts.push_back([arme, effet.classe])
	return ajouts


func ethbk_retirer_classes(ajouts: Array) -> void:
	for ajout in ajouts:
		ajout[0].sets.erase(ajout[1])


func ethbk_a_la_classe(arme, classe) -> bool:
	for set in arme.sets:
		if set.my_id == classe.my_id:
			return true
	return false


func get_stat_gain(stat_hash: int, player_index: int) -> float:
	var gain = .get_stat_gain(stat_hash, player_index)
	for effet in ethbk_effets_perso(player_index):
		if effet is ETHBK_GAIN_PAR_VAGUE_RD and Keys.generate_hash(effet.stat_gain) == stat_hash:
			gain += effet.bonus_actuel() / 100.0
	return gain


# Les effets de la fiche du perso de ce joueur (liste vide hors partie)
func ethbk_effets_perso(player_index: int) -> Array:
	if player_index < 0 or player_index >= players_data.size():
		return []
	var perso = get_player_character(player_index)
	if perso == null:
		return []
	return perso.effects


# L'effet « Stat figée » du perso pour cette stat, ou null
func ethbk_stat_figee(stat_hash: int, player_index: int):
	for effet in ethbk_effets_perso(player_index):
		if effet is ETHBK_STAT_FIGEE_RD and Keys.generate_hash(effet.stat_figee) == stat_hash:
			return effet
	return null
