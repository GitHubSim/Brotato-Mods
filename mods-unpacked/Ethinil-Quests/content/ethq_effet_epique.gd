extends "res://items/global/effect.gd"

# =============================================================================
#  Ligne automatique EN HAUT de la fiche d'une quête ÉPIQUE (case « Epic »,
#  mod Ethinil-Quests) : l'icône « ! » dorée puis, en doré,
#  « Cette quête modifie fortement la manière de jouer de votre personnage. »
#  Ajoutée toute seule par ETHQ.ajouter_quete() : rien dans l'Inspecteur.
#  La couleur « epique » vient de la palette Signature (signature_palette.tres).
#  « Key » vide : le jeu ne l'applique pas, c'est juste du texte.
# =============================================================================

const ETHQ_ICONE = "res://mods-unpacked/Ethinil-Quests/content/icones/ethq_epique.png"
const ETHQ_TAILLE_ICONE = 22


static func get_id() -> String:
	return "ethq_epique"


func get_text(_player_index: int, _colored: bool = true) -> String:
	return "[img=" + str(ETHQ_TAILLE_ICONE) + "]" + ETHQ_ICONE + "[/img] [c=epique]" + tr("ETHQ_EPIQUE") + "[/c]"
