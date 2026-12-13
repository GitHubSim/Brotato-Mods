extends "res://main.gd"

# =============================================================================
#  Extension de main.gd (la scène de combat, recréée à chaque vague) pour le
#  Super Guerrier : au début de la vague, chaque joueur dont le personnage a
#  l'effet « Téléportation éclair » reçoit son nœud de téléportation.
#
#  Les extensions de main.gd de TOUS les mods s'empilent sur le même objet
#  (Transformations en a déjà une) : tout ce qu'on ajoute ici commence par
#  « ethsg_ » pour ne rien écraser.
# =============================================================================

const ETHSG_EFFET_TELEPORTATION = preload("res://mods-unpacked/Ethinil-SuperGuerrier/content/teleportation/ethsg_effet_teleportation.gd")
const ETHSG_NOEUD_TELEPORTATION = preload("res://mods-unpacked/Ethinil-SuperGuerrier/content/teleportation/ethsg_teleportation_noeud.gd")


# Fonction ordinaire (pas automatique) : on appelle d'abord la version
# d'avant avec le point (celle du jeu, ou de Transformations), PUIS on ajoute
# la nôtre.
func _on_EntitySpawner_players_spawned(players: Array) -> void:
	._on_EntitySpawner_players_spawned(players)
	for player_index in players.size():
		var joueur = players[player_index]
		if not is_instance_valid(joueur):
			continue
		var reglages = _ethsg_effet_teleportation(player_index)
		if reglages == null:
			continue
		var noeud = ETHSG_NOEUD_TELEPORTATION.new()
		noeud.init(self, player_index, reglages, joueur)
		add_child(noeud)


# L'effet « Téléportation éclair » du personnage de ce joueur (ou null)
func _ethsg_effet_teleportation(player_index: int):
	var perso = RunData.get_player_character(player_index)
	if perso == null:
		return null
	for effet in perso.effects:
		if effet is ETHSG_EFFET_TELEPORTATION:
			return effet
	return null
