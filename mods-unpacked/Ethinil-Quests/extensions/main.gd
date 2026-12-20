extends "res://main.gd"

# =============================================================================
#  SUIVI DES OBJECTIFS pendant la vague (mod Ethinil-Quests) :
#   - ennemi tué par un joueur : _on_enemy_died ;
#   - arbre abattu : voir extensions/neutral.gd ;
#   - « une vague sans dégâts » : on écoute le signal « took_damage » de
#     chaque joueur (une esquive ne compte pas), puis on vérifie à la fin
#     de la vague (_on_WaveTimer_timeout). Chaque vague propre fait
#     avancer le compteur de 1 ; la quête est faite quand on atteint
#     « Count » (14/12 : pas forcément d'affilée, une vague touchée ne
#     remet pas le compteur à zéro).
#  La scène « main » est recréée à chaque vague : _ethq_touche repart à zéro.
# =============================================================================

const ETHQ_SUIVI = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_suivi.gd")
const ETHQ_OBJECTIF = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_effet_objectif.gd")

var _ethq_touche = [false, false, false, false]
var _ethq_branche = false


# On branche l'écoute des dégâts dès que les joueurs existent (une fois).
# Godot 3 : le _process du jeu est appelé aussi (pas de « . »)
func _process(_delta: float) -> void:
	if _ethq_branche or _players.empty():
		return
	_ethq_branche = true
	for i in _players.size():
		if is_instance_valid(_players[i]) and not _players[i].is_connected("took_damage", self, "_ethq_joueur_touche"):
			var _e = _players[i].connect("took_damage", self, "_ethq_joueur_touche", [i])


# Le signal du jeu envoie 10 valeurs (player.gd, take_damage) ; on ajoute i
func _ethq_joueur_touche(_unite, valeur, _recul, _crit, esquive, protege, _a, _args, _type, _b, i: int) -> void:
	if not esquive and not protege and valeur > 0:
		_ethq_touche[i] = true


func _on_enemy_died(enemy: Enemy, args: Entity.DieArgs) -> void:
	._on_enemy_died(enemy, args)
	if not _cleaning_up and args.enemy_killed_by_player and args.killed_by_player_index >= 0:
		ETHQ_SUIVI.avancer(args.killed_by_player_index, ETHQ_OBJECTIF.Objective.KILL_ENEMIES, 1, self)
		# Un ennemi MÉCA (Primal Dread) compte aussi pour KILL_MECA_ENEMIES.
		# avancer() ne fait rien si la quête du joueur a un autre objectif.
		if enemy._is_meca:
			ETHQ_SUIVI.avancer(args.killed_by_player_index, ETHQ_OBJECTIF.Objective.KILL_MECA_ENEMIES, 1, self)


func _on_WaveTimer_timeout() -> void:
	for i in _players.size():
		var obj = ETHQ_SUIVI.objectif(i)
		if obj == null or obj.objective != ETHQ_OBJECTIF.Objective.WAVE_WITHOUT_DAMAGE:
			continue
		if not _ethq_touche[i] and is_instance_valid(_players[i]) and not _players[i].dead:
			ETHQ_SUIVI.avancer(i, ETHQ_OBJECTIF.Objective.WAVE_WITHOUT_DAMAGE, 1, self)
	._on_WaveTimer_timeout()
