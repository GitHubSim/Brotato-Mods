extends "res://mods-unpacked/Ethinil-Transformations/content/formes/ethtr_forme.gd"

# =============================================================================
#  Effet de forme « Stats » : change des stats pendant la transformation.
#
#  Human Form Stats / Values : les stats de la forme humaine (hors
#    transformation), à ANNULER pendant la transformation. Elles doivent être
#    données au perso par de vrais effets du jeu (comme le Bagarreur : un
#    effet « stat_hp_regeneration » à -10 dans ses Effects), qui s'affichent
#    avec les phrases du jeu. Mettez ici les mêmes valeurs. Liste vide = rien
#    n'est annulé.
#  Transformed Stats / Values : les stats AJOUTÉES pendant la transformation.
#  Bonus Per Transformation Stats / Values : bonus de la FORME qui grandit
#    à chaque transformation : à la n-ième transformation de la partie, on
#    ajoute « valeur × n » pendant la forme, retiré au retour comme le reste.
#    Ex. Loup-garou : +1 % Dégâts, Vitesse et Vitesse d'attaque par pleine
#    lune -> 1re pleine lune +1 %, 5e pleine lune +5 % (en loup seulement).
#    Le nombre vient du moteur (ethtr_nb_transformations).
#  Gain Per Transformation Stats / Values : stats GAGNÉES POUR DE BON à
#    chaque transformation (jamais retirées) : elles s'empilent au fil de la
#    partie, en forme humaine comme transformée. Ex. Loup-garou
#    (Lycanthropie) : +1 % Dégâts, Vitesse et Vitesse d'attaque par pleine
#    lune.
#
#  Exemple (Loup-garou) :
#    Human Form Stats  = stat_hp_regeneration, stat_melee_damage, ...
#    Human Form Values = -10, -3, ...
#    Transformed Stats  = stat_hp_regeneration
#    Transformed Values = 30
#    -> en loup : plus de malus, et +30 régén
#
#  Noms des stats : ceux du jeu (stat_max_hp, stat_hp_regeneration,
#  stat_lifesteal, stat_percent_damage, stat_melee_damage, stat_ranged_damage,
#  stat_elemental_damage, stat_attack_speed, stat_crit_chance, stat_range,
#  stat_armor, stat_dodge, stat_speed, stat_luck, stat_harvesting…).
# =============================================================================

export(Array, String) var human_form_stats = []
export(Array, int) var human_form_values = []
export(Array, String) var transformed_stats = []
export(Array, int) var transformed_values = []
export(Array, String) var bonus_per_transformation_stats = []
export(Array, int) var bonus_per_transformation_values = []
export(Array, String) var gain_per_transformation_stats = []
export(Array, int) var gain_per_transformation_values = []
# true = la patate retrouve tous ses PV en se transformant (sans chiffre
# vert de soin : ce n'est pas un soin du jeu, les objets « quand vous êtes
# soigné » ne réagissent pas)
export(bool) var full_heal_on_transform = false

# Le multiplicateur appliqué (n) est noté sur RunData, par joueur : retirer()
# enlève exactement ce qui a été ajouté, même si on l'appelle deux fois.
const CLE_BONUS = "ethtr_bonus_par_transformation_"


func appliquer(player_index: int, joueur) -> void:
	modifier_stats(player_index, human_form_stats, human_form_values, -1)
	modifier_stats(player_index, transformed_stats, transformed_values, 1)
	# Pour de bon : retirer() n'y touche pas
	modifier_stats(player_index, gain_per_transformation_stats, gain_per_transformation_values, 1)
	if full_heal_on_transform:
		_soigner_completement(joueur)
	if bonus_per_transformation_stats.empty():
		return
	var n = _nb_transformations(player_index, joueur)
	if n > 0:
		modifier_stats(player_index, bonus_per_transformation_stats, _valeurs_fois(n), 1)
		RunData.set_meta(_cle(player_index), n)


func retirer(player_index: int, _joueur) -> void:
	modifier_stats(player_index, transformed_stats, transformed_values, -1)
	modifier_stats(player_index, human_form_stats, human_form_values, 1)
	var cle = _cle(player_index)
	if RunData.has_meta(cle):
		var n = int(RunData.get_meta(cle))
		if n > 0:
			modifier_stats(player_index, bonus_per_transformation_stats, _valeurs_fois(n), -1)
		RunData.remove_meta(cle)


# Paliers gardés (14/12) : les stats restent pendant la boutique, pour que
# la fiche, les dégâts affichés et la Chance (tirage des objets) soient les
# bons. Les stats sont dans les effets du joueur, sauvegardés avec la partie.
# Sauf les « Bonus Per Transformation » : leur multiplicateur est noté sur
# RunData (pas sauvegardé), on garde alors l'ancien fonctionnement.
func garde_en_boutique() -> bool:
	return bonus_per_transformation_stats.empty()


# Les PV max de la forme d'abord (update_player_stats), puis PV = PV max.
# Le moteur recalcule encore après tous les effets de forme : les bonus de
# PV max ajoutés ensuite sont donnés en plus par le jeu.
static func _soigner_completement(joueur) -> void:
	if joueur == null or not is_instance_valid(joueur):
		return
	joueur.update_player_stats()
	joueur.current_stats.health = joueur.max_stats.health
	joueur.emit_signal("health_updated", joueur, joueur.current_stats.health, joueur.max_stats.health)


func _cle(player_index: int) -> String:
	return CLE_BONUS + str(get_instance_id()) + "_" + str(player_index)


func _valeurs_fois(n: int) -> Array:
	var valeurs = []
	for v in bonus_per_transformation_values:
		valeurs.append(v * n)
	return valeurs


# Combien de fois ce joueur s'est transformé depuis le début de la partie
# (la transformation en cours comprise), d'après le moteur
func _nb_transformations(player_index: int, joueur) -> int:
	if joueur == null or not is_instance_valid(joueur) or not joueur.is_inside_tree():
		return 0
	var scene = joueur.get_tree().current_scene
	if scene != null and scene.has_method("ethtr_nb_transformations"):
		return scene.ethtr_nb_transformations(player_index)
	return 0
