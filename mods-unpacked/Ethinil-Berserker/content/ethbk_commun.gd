extends Reference

# =============================================================================
#  Outils communs du Berserker (fonctions « static » : pas besoin de créer
#  d'objet, on les appelle sur le script chargé).
#
#  Utilisation dans une extension :
#      const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
#      if ETHBK_COMMUN.tirer_ambiance(): …
#
#  Unity : une classe statique d'utilitaires (static class Utils).
# =============================================================================

const ID_PERSO = "character_ethbk_berserker"


# Ce joueur joue-t-il le Berserker ?
static func est_berserker(player_index: int) -> bool:
	var perso = RunData.get_player_character(player_index)
	return perso != null and perso.my_id == ID_PERSO


# Nombre de Berserker dans la partie (0 à 4)
static func nombre_berserkers() -> int:
	var n = 0
	for i in RunData.get_player_count():
		if est_berserker(i):
			n += 1
	return n


# AMBIANCE : part des matériaux, arbres et fruits « corrompus » (rouges).
# Seul : 1 ; à 2 joueurs dont 1 Berserker : 1/2 ; à 3 : 1/3 ; à 4 : 1/4.
# Deux Berserker à 4 joueurs : 2/4.
static func part_ambiance() -> float:
	var total = RunData.get_player_count()
	if total <= 0:
		return 0.0
	return float(nombre_berserkers()) / total


# Tirage au sort pour UN objet : true = cet objet est corrompu.
# randf() donne un nombre au hasard entre 0 et 1 : il est sous la part
# demandée dans exactement cette proportion des cas.
static func tirer_ambiance() -> bool:
	var part = part_ambiance()
	if part <= 0.0:
		return false
	if part >= 1.0:
		return true
	return randf() < part


# Le Berserker de ce joueur est-il dans le palier « rage » ?
# On le demande à la scène de combat (main), étendue par Transformations.
# « noeud » : n'importe quel nœud de la scène (une fonction static n'a pas
# accès à get_tree() toute seule).
const PALIER_RAGE = "rage"   # case « Tier Name » de berserker_palier_rage.tres


static func en_rage(noeud: Node, player_index: int) -> bool:
	if noeud == null or not noeud.is_inside_tree():
		return false
	var main = noeud.get_tree().current_scene
	if main == null or not main.has_method("ethtr_palier_atteint"):
		return false
	var palier = main.ethtr_palier_atteint(player_index)
	return palier != null and palier.tier_name == PALIER_RAGE


const PALIER_FATIGUE = "fatigue"   # case « Tier Name » de berserker_palier_fatigue.tres

static func en_fatigue(noeud: Node, player_index: int) -> bool:
	if noeud == null or not noeud.is_inside_tree():
		return false
	var main = noeud.get_tree().current_scene
	if main == null or not main.has_method("ethtr_palier_atteint"):
		return false
	var palier = main.ethtr_palier_atteint(player_index)
	return palier != null and palier.tier_name == PALIER_FATIGUE
