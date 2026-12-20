extends "res://items/global/effect.gd"

# =============================================================================
#  L'OBJECTIF d'une quête (mod Ethinil-Quests). Une seule par quête.
#   - Objective : ce qu'il faut faire (liste ci-dessous) ;
#   - Count : combien (ennemis, arbres…) ;
#   - Text Key : la phrase, avec {0} = Count (ex. « Éliminer {0} ennemis. »).
#  Le suivi est fait par extensions/main.gd ; l'avancement est rangé dans
#  content/ethq_suivi.gd. Pendant la partie, la fiche affiche l'avancement
#  (« 37 / 100 ») ; « Accomplie ! » est sur sa propre ligne
#  (ethq_effet_statut.gd).
#
#  CUSTOM : l'objectif est suivi par un AUTRE mod (ex. la hache-démon du
#  Berserker), qui appelle ETHQ_SUIVI.accomplir(player_index) lui-même.
#
#  KILL_MECA_ENEMIES (12/12) : tuer des ennemis MÉCAS de Primal Dread
#  (case « _is_meca » de enemy.gd). Ajouté À LA FIN de la liste exprès :
#  un .tres garde le NUMÉRO de la valeur (0, 1, 2…), pas son nom. Insérer
#  au milieu décalerait les quêtes déjà faites (Unity : pareil pour un
#  enum sérialisé).
# =============================================================================

enum Objective { KILL_ENEMIES, DESTROY_TREES, WAVE_WITHOUT_DAMAGE, CUSTOM, KILL_MECA_ENEMIES }

export(Objective) var objective = Objective.KILL_ENEMIES
export(int) var count = 100

const ETHQ_SUIVI = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_suivi.gd")


static func get_id() -> String:
	return "ethq_objectif"


func get_text(player_index: int, _colored: bool = true) -> String:
	var texte = tr("ETHQ_OBJECTIF") + " " + tr(text_key).format([count])
	var etat = ETHQ_SUIVI.etat(player_index)
	if etat.empty():
		return texte
	if etat.faite:
		return texte
	if objective == Objective.KILL_ENEMIES or objective == Objective.DESTROY_TREES or objective == Objective.KILL_MECA_ENEMIES or objective == Objective.WAVE_WITHOUT_DAMAGE:
		return texte + " (%d / %d)" % [min(etat.compte, count), count]
	return texte
