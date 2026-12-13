extends "res://items/global/effect.gd"

# =============================================================================
#  CONDITION « L'ARME IMPOSÉE L'EMPORTE » (mod Ethinil-Quests)
#
#  À mettre dans les « Conditions » d'une quête qui impose son arme (ex. la
#  hache-démon). Quand la quête est prise, elle met en veille les règles
#  du PERSO qui fausseraient cette arme :
#    - armes de départ en plus (Bagarreur : Poing, Cinglé : Couteau,
#      Cyborg, Ingénieur, Plongeur, Sauvageon…) ;
#    - bonus de classe d'armes (Cinglé, Fantôme, Sauvageon, Plongeur…) ;
#    - bonus d'ensemble (Manchot : +3) ;
#    - bonus / malus selon le grade des armes (Roi) ;
#    - emplacements d'arme gagnés à la place des stats (Bébé) ;
#    - caisses qui donnent des armes (Survivant).
#  Pas besoin de toucher aux limites de grade (Chevalier, Marin,
#  Sauvageon) : le jeu ne s'en sert que pour la boutique et « Combiner ».
#
#  Ça marche pour tous les persos, ceux des autres mods compris, s'ils
#  utilisent ces effets du jeu. Les objets achetés PENDANT la partie
#  gardent leurs effets : seules les règles du perso sont neutralisées.
#
#  Si le joueur revient en arrière, unapply() remet tout comme avant.
#  Rien à régler dans l'Inspecteur : « Key » reste vide.
# =============================================================================

# Ce qu'on a mis en veille, par joueur (pour le remettre en cas de retour)
var _ethq_sauve = {}


func apply(player_index: int) -> void:
	var effects = RunData.get_player_effects(player_index)
	_ethq_sauve[player_index] = {
		"armes_depart": effects[Keys.starting_weapon_hash].duplicate(true),
		"classes": effects[Keys.weapon_class_bonus_hash].duplicate(true),
		"ensemble": effects[Keys.weapon_set_bonus_hash],
		"grade_iv": effects[Keys.tier_iv_weapon_effects_hash].duplicate(true),
		"grade_i": effects[Keys.tier_i_weapon_effects_hash].duplicate(true),
		"emplacements": effects[Keys.weapon_slot_upgrades_hash],
		"caisses": effects[Keys.effect_crate_give_weapon_hash],
	}
	effects[Keys.starting_weapon_hash] = []
	effects[Keys.weapon_class_bonus_hash] = []
	effects[Keys.weapon_set_bonus_hash] = 0
	effects[Keys.tier_iv_weapon_effects_hash] = []
	effects[Keys.tier_i_weapon_effects_hash] = []
	effects[Keys.weapon_slot_upgrades_hash] = 0
	effects[Keys.effect_crate_give_weapon_hash] = 0
	# Le Roi : retire aussi les bonus de grade déjà comptés
	RunData.update_tier_iv_weapon_bonuses(player_index)
	RunData.update_tier_i_weapon_bonuses(player_index)


func unapply(player_index: int) -> void:
	if not _ethq_sauve.has(player_index):
		return
	var s = _ethq_sauve[player_index]
	var effects = RunData.get_player_effects(player_index)
	effects[Keys.starting_weapon_hash] = s.armes_depart
	effects[Keys.weapon_class_bonus_hash] = s.classes
	effects[Keys.weapon_set_bonus_hash] = s.ensemble
	effects[Keys.tier_iv_weapon_effects_hash] = s.grade_iv
	effects[Keys.tier_i_weapon_effects_hash] = s.grade_i
	effects[Keys.weapon_slot_upgrades_hash] = s.emplacements
	effects[Keys.effect_crate_give_weapon_hash] = s.caisses
	RunData.update_tier_iv_weapon_bonuses(player_index)
	RunData.update_tier_i_weapon_bonuses(player_index)
	_ethq_sauve.erase(player_index)


# Ce perso a-t-il une règle que cette condition met en veille ? (pour le
# « P.S. : Le personnage a été adapté… » de la fiche, ethq_effet_ps.gd)
# On lit la fiche du perso, comme pour Required Weapon.
const ETHQ_CLES_ADAPTEES = ["effect_weapon_class_bonus", "weapon_set_bonus", "weapon_slot_upgrades", "effect_crate_give_weapon"]
const ETHQ_LISTES_ADAPTEES = ["starting_weapon", "tier_iv_weapon_effects", "tier_i_weapon_effects"]


func adapte_perso(perso) -> bool:
	if perso == null:
		return false
	for e in perso.effects:
		if e == null:
			continue
		if ETHQ_CLES_ADAPTEES.has(e.key.to_lower()) and e.value != 0:
			return true
		if ETHQ_LISTES_ADAPTEES.has(e.custom_key):
			return true
	return false


# Condition cachée : pas de ligne dans la fiche
func get_text(_player_index: int, _colored: bool = true) -> String:
	return ""
