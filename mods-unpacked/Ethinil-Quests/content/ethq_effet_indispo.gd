extends "res://items/global/effect.gd"

# =============================================================================
#  Ligne automatique EN HAUT de la fiche d'une quête (mod Ethinil-Quests) :
#  « Cette quête n'est pas disponible pour ce personnage. » en rouge,
#  seulement si le perso de CE joueur ne peut pas la prendre (carte grisée).
#  Sous le nom, le jeu n'a qu'un petit bouton de largeur fixe (la
#  catégorie) : on y écrit juste « Indisponible », la phrase entière est ici.
#  Ajoutée toute seule par ETHQ.ajouter_quete() à TOUTES les quêtes.
#  « Key » vide : le jeu ne l'applique pas, c'est juste du texte.
# =============================================================================

const ETHQ_ROUGE = "#ff4f4f"

# La quête, en référence faible (la quête contient cette ligne)
var quete_ref = null


static func get_id() -> String:
	return "ethq_indispo"


func get_text(player_index: int, _colored: bool = true) -> String:
	var quete = quete_ref.get_ref() if quete_ref != null else null
	if quete == null or player_index < 0 or player_index >= RunData.get_player_count():
		return ""
	var perso = RunData.get_player_character(player_index)
	if perso == null or quete.accepte_perso(perso):
		return ""
	return "[color=" + ETHQ_ROUGE + "]" + tr("ETHQ_INDISPONIBLE") + "[/color]"
