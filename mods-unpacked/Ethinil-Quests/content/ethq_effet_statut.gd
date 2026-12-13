extends "res://items/global/effect.gd"

# =============================================================================
#  La ligne d'ÉTAT d'une quête (mod Ethinil-Quests), sous la récompense :
#   - pendant la partie : « Pas encore accomplie » en rouge, puis
#     « Accomplie ! » en vert ;
#   - sur l'écran du choix (pas encore de partie) : rien (ligne cachée,
#     car un texte vide masque la ligne dans la fiche).
#  Les couleurs sont celles du jeu (réglages d'accessibilité compris).
# =============================================================================

const ETHQ_SUIVI = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_suivi.gd")


static func get_id() -> String:
	return "ethq_statut"


func get_text(player_index: int, _colored: bool = true) -> String:
	var etat = ETHQ_SUIVI.etat(player_index)
	if etat.empty():
		return ""
	if etat.faite:
		return "[color=#" + ProgressData.settings.color_positive + "]" + tr("ETHQ_ACCOMPLIE") + "[/color]"
	return "[color=#" + ProgressData.settings.color_negative + "]" + tr("ETHQ_PAS_ACCOMPLIE") + "[/color]"
