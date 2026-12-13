extends "res://main.gd"

# =============================================================================
#  Extension de main.gd propre à la Magical Girl.
#
#  La transformation elle-même (mi-vague, bonus, cinématique, retour) est
#  maintenant faite par le MOTEUR du mod Transformations (notre dépendance).
#  Ici ne restent que les mécaniques de la MG et de ses objets :
#    - le défi « Cœur d'héroïne » (compte les transformations, grâce au
#      signal ethtr_transformation_commencee du moteur) ;
#    - le Miracle stellaire (Cristal stellaire) ;
#    - le Coup de grâce de la Rose Écarlate.
#
#  Les deux extensions (celle de Transformations et la nôtre) sont empilées
#  sur LA MÊME scène de combat : on peut donc écouter un signal du moteur
#  avec connect(…, self, …).
# =============================================================================

const EthmgEffetMiracle = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/effects/mg_effet_miracle.gd")
const EthmgEffetRoseEcarlate = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/effects/mg_effet_rose_ecarlate.gd")

# Défi « Cœur d'héroïne » : le compteur est dans son propre script (il sert
# aussi au démarrage du jeu, depuis mod_main.gd)
const EthmgCompteur = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/challenges/mg_compteur_transformations.gd")


# Pas de ._ready() ici : Godot appelle lui-même le _ready() du jeu AVANT
# le nôtre (fonction « automatique »). L'écrire le ferait tourner deux fois.
func _ready() -> void:
	# Les transformations de la Magical Girl comptent pour le défi (voir
	# _ethmg_sur_transformation : pas celles des autres persos).
	var _e = connect("ethtr_transformation_commencee", self, "_ethmg_sur_transformation")
	# Si l'objectif était déjà atteint mais pas validé (au démarrage, la
	# sauvegarde n'était pas encore chargée), on le valide maintenant
	EthmgCompteur.new().verifier()


# Le moteur émet ce signal pour TOUTES les transformations (Loup-garou,
# paliers du Super Guerrier…) et pour chaque joueur. On ne compte que celles
# de la Magical Girl : « nom » = le réglage « Transformation Name » de sa
# transformation (magical_girl_effect_transformation.tres). En coop, si deux
# joueurs jouent la MG, les deux comptent ; un Loup-garou à côté, non.
const ETHMG_NOM_TRANSFORMATION = "magical_girl"


func _ethmg_sur_transformation(_player_index: int, nom: String) -> void:
	if nom != ETHMG_NOM_TRANSFORMATION:
		return
	EthmgCompteur.new().ajouter(1)


# Fin de la vague : d'abord le Miracle stellaire, puis la suite (le moteur
# de Transformations ramène la MG à la normale, puis le jeu finit la vague)
func _on_WaveTimer_timeout() -> void:
	_ethmg_miracle_stellaire()
	._on_WaveTimer_timeout()


# Miracle stellaire (Cristal stellaire) : à la fin de la vague, des PV max
# permanents selon les soins reçus pendant la vague. Le jeu compte déjà ces
# soins dans player.gd (_total_healed_this_wave, remis à zéro à chaque
# vague puisque la patate est recréée). RunData.add_stat = bonus définitif,
# comme les stats gagnées en montant de niveau.
func _ethmg_miracle_stellaire() -> void:
	for player_index in RunData.get_player_count():
		if player_index >= _players.size() or not is_instance_valid(_players[player_index]):
			continue
		var joueur = _players[player_index]
		if joueur.dead:
			continue
		for item in RunData.get_player_items(player_index):
			for effet in item.effects:
				if effet is EthmgEffetMiracle:
					var gain = effet.calculer_gain(joueur._total_healed_this_wave)
					if gain > 0:
						RunData.add_stat(Keys.stat_max_hp_hash, gain, player_index)


# =============================================================================
#  Rose Écarlate — Coup de grâce : ses coups critiques peuvent charmer.
#
#  Le jeu branche chaque unité qui apparaît sur ses effets visuels
#  (connect_visual_effects : chiffres de dégâts, étincelles…). On profite de
#  ce moment pour écouter aussi le signal « took_damage » de chaque ENNEMI.
#  Ce signal dit si le coup était critique (is_crit) et qui l'a porté
#  (args.from_player_index).
# =============================================================================
func connect_visual_effects(unit: Unit) -> void:
	.connect_visual_effects(unit)
	if unit is Enemy and not unit.is_connected("took_damage", self, "_ethmg_coup_de_grace"):
		if _ethmg_joueurs_rose_ecarlate().empty():
			return
		var _e = unit.connect("took_damage", self, "_ethmg_coup_de_grace")


func _ethmg_coup_de_grace(unit, _value, _knockback, is_crit, _is_dodge, _is_protected, _armor, args, _hit_type, _one_shot) -> void:
	if not is_crit or args == null or not is_instance_valid(unit) or unit.dead:
		return
	var player_index = args.from_player_index
	var effet = _ethmg_effet_rose_ecarlate(player_index)
	if effet == null or randf() >= effet.charme_critique / 100.0:
		return
	# On réutilise le charme du jeu : le petit comportement posé sur l'ennemi
	# (effect_behaviors/enemies/charm_enemy_effect_behavior.gd), avec les
	# mêmes garde-fous que lui (pas les boss, pas plus de X charmés…)
	for comportement in unit.effect_behaviors.get_children():
		if comportement.has_method("charm") and "charmed" in comportement:
			if comportement.charmed or unit.is_loot or unit is Boss or not unit.can_be_charmed:
				return
			if RunData.current_charmed_enemies[player_index] >= comportement.max_charm_count:
				return
			comportement.charm(player_index)
			return


func _ethmg_effet_rose_ecarlate(player_index: int):
	if player_index < 0 or player_index >= RunData.get_player_count():
		return null
	var perso = RunData.get_player_character(player_index)
	if perso == null:
		return null
	for effet in perso.effects:
		if effet is EthmgEffetRoseEcarlate:
			return effet
	return null


func _ethmg_joueurs_rose_ecarlate() -> Array:
	var liste = []
	for player_index in RunData.get_player_count():
		if _ethmg_effet_rose_ecarlate(player_index) != null:
			liste.append(player_index)
	return liste
