extends "res://main.gd"

# =============================================================================
#  Extension de main.gd propre à la Magical Girl.
#
#  La transformation elle-même (mi-vague, bonus, cinématique, retour) est
#  maintenant faite par le MOTEUR du mod Transformations (notre dépendance).
#  Ici ne restent que les mécaniques de la MG et de ses objets :
#    - le défi « Cœur d'héroïne » (compte les transformations, grâce au
#      signal ethtr_transformation_commencee du moteur) ;
#    - le Miracle stellaire (Cristal stellaire).
#
#  Les deux extensions (celle de Transformations et la nôtre) sont empilées
#  sur LA MÊME scène de combat : on peut donc écouter un signal du moteur
#  avec connect(…, self, …).
# =============================================================================

const EthmgEffetMiracle = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/effects/mg_effet_miracle.gd")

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
