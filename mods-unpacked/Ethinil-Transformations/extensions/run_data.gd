extends "res://singletons/run_data.gd"

# =============================================================================
#  Extension de RunData (le singleton qui garde l'état de la partie).
#
#  can_pick_up_consumable() : le jeu demande « ce joueur peut-il ramasser ce
#  consommable ? » avant de le ramasser ou de l'attirer. On répond « non »
#  pour les consommables refusés par un effet de forme « Refus de
#  consommables » (content/formes/ethtr_forme_refus_consommables.gd).
#
#  Les refus sont rangés sur les données du joueur (players_data[i]) avec
#  set_meta : au Recommencer, le jeu recrée ces données, donc les refus de
#  l'ancienne partie disparaissent d'eux-mêmes.
#
#  Refus PERMANENT (content/ethtr_effet_refus_permanent.gd) : on regarde les
#  effets du perso directement, à chaque fois.
#
#  add_item_displayed() : le jeu ajoute l'apparence d'un objet sur la
#  patate. On la retire aussitôt si un effet « Cacher des apparences » du
#  perso liste cet objet (content/ethtr_effet_cacher_apparences.gd).
#
#  get_players_effect_bool() : pour la ligne « Visibilité » des objets
#  (ex. Feu de camp), le jeu ne l'affiche qu'en Danger 6 ou si un joueur a
#  le brouillard permanent de l'Homme des cavernes (fog_of_war_permanent,
#  items/global/effect.gd, get_arg_value). Notre brouillard permanent
#  (effet de forme Brouillard, case « Strength Before Form ») compte aussi.
#
#  Fonctions ORDINAIRES : on appelle la version du jeu avec le point.
# =============================================================================

const ETHTR_META_REFUS = "ethtr_refus_consommables"
const ETHTR_REFUS_PERMANENT = preload("res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_refus_permanent.gd")
const ETHTR_CACHER_APPARENCES = preload("res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_cacher_apparences.gd")
const ETHTR_FORME_BROUILLARD_RD = preload("res://mods-unpacked/Ethinil-Transformations/content/formes/ethtr_forme_brouillard.gd")


func get_players_effect_bool(key: int) -> bool:
	if key == Keys.fog_of_war_permanent_hash and ethtr_brouillard_permanent():
		return true
	return .get_players_effect_bool(key)


# Un joueur a-t-il un brouillard permanent (case « Strength Before Form ») ?
func ethtr_brouillard_permanent() -> bool:
	for i in get_player_count():
		var perso = get_player_character(i)
		if perso == null:
			continue
		for effet in perso.effects:
			if not "form_effects" in effet:
				continue
			for forme in effet.form_effects:
				if forme is ETHTR_FORME_BROUILLARD_RD and not forme.strength_before_form.empty():
					return true
	return false


func can_pick_up_consumable(consumable_data: ConsumableData, player_index: int) -> bool:
	if ethtr_refuse(consumable_data, player_index):
		return false
	return .can_pick_up_consumable(consumable_data, player_index)


func ethtr_refuse(consumable_data, player_index: int) -> bool:
	if consumable_data == null or player_index < 0 or player_index >= players_data.size():
		return false
	var perso = get_player_character(player_index)
	if perso != null:
		for effet in perso.effects:
			if effet is ETHTR_REFUS_PERMANENT and effet.refuse(consumable_data):
				return true
	var donnees = players_data[player_index]
	if not donnees.has_meta(ETHTR_META_REFUS):
		return false
	return donnees.get_meta(ETHTR_META_REFUS).has(consumable_data.my_id_hash)


# sens = +1 (la forme commence) ou -1 (elle finit)
func ethtr_refus_modifier(player_index: int, id_hash: int, sens: int) -> void:
	if player_index < 0 or player_index >= players_data.size():
		return
	var donnees = players_data[player_index]
	var refus: Dictionary = donnees.get_meta(ETHTR_META_REFUS) if donnees.has_meta(ETHTR_META_REFUS) else {}
	refus[id_hash] = refus.get(id_hash, 0) + sens
	if refus[id_hash] <= 0:
		refus.erase(id_hash)
	donnees.set_meta(ETHTR_META_REFUS, refus)


func add_item_displayed(new_item: ItemData, player_index: int) -> void:
	.add_item_displayed(new_item, player_index)
	var perso = get_player_character(player_index)
	if perso == null:
		return
	for effet in perso.effects:
		if effet is ETHTR_CACHER_APPARENCES and effet.hidden_items.has(new_item.my_id):
			var apparences: Array = players_data[player_index].appearances
			for apparence in new_item.item_appearances:
				apparences.erase(apparence)
			return
