extends "res://items/global/effect.gd"

# =============================================================================
#  Ligne automatique EN HAUT de la fiche d'une quête (mod Ethinil-Quests),
#  en gris : « Le personnage a été adapté pour pouvoir tout de même suivre
#  cette quête. » (ex-« P.S. », d'où le nom du fichier)
#  Ajoutée toute seule par ETHQ.ajouter_quete() quand une des Conditions
#  sait adapter un perso (une fonction adapte_perso(), comme
#  ethq_effet_arme_imposee.gd). Elle ne s'affiche QUE si le perso de CE
#  joueur est concerné (ex. le Roi, le Manchot), pas pour les autres.
#  « Key » vide : le jeu ne l'applique pas, c'est juste du texte.
# =============================================================================

# La quête, en référence faible (la quête contient cette ligne : une
# référence normale dans les deux sens bloquerait la mémoire)
var quete_ref = null


static func get_id() -> String:
	return "ethq_ps"


func get_text(player_index: int, _colored: bool = true) -> String:
	var quete = quete_ref.get_ref() if quete_ref != null else null
	if quete == null or player_index < 0 or player_index >= RunData.get_player_count():
		return ""
	var perso = RunData.get_player_character(player_index)
	# Un perso qui ne peut pas prendre la quête : pas de P.S.
	if perso == null or not quete.accepte_perso(perso):
		return ""
	for c in quete.conditions:
		if c != null and c.has_method("adapte_perso") and c.adapte_perso(perso):
			return "[color=#9a9a9a]" + tr("ETHQ_PS_ADAPTE") + "[/color]"
	return ""
