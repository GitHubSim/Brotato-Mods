extends "res://items/global/effect.gd"

# =============================================================================
#  Ligne automatique de la fiche d'une quête (mod Ethinil-Quests) :
#  « Quête prévue pour : » suivi des TÊTES des persos (leurs icônes)
#  Ajoutée toute seule par ETHQ.ajouter_quete() quand la quête a des
#  « Owner Characters » : rien à faire dans l'Inspecteur.
#  Les icônes viennent des fiches des persos (mods compris).
#  « Key » vide : le jeu ne l'applique pas, c'est juste du texte.
# =============================================================================

var ids = []   # les my_id des persos pour qui la quête est prévue

# Taille des têtes dans la fiche, en pixels. [img=32]chemin[/img] : le
# BBCode du RichTextLabel de Godot 3 qui affiche une image redimensionnée
# (Unity : un <sprite> de TextMeshPro).
const ETHQ_TAILLE_TETE = 48


static func get_id() -> String:
	return "ethq_proprietaire"


func get_text(_player_index: int, _colored: bool = true) -> String:
	var tetes = ""
	for id in ids:
		for perso in ItemService.characters:
			if perso.my_id == id and perso.icon != null and perso.icon.resource_path != "":
				tetes += " [img=" + str(ETHQ_TAILLE_TETE) + "]" + perso.icon.resource_path + "[/img]"
	if tetes == "":
		return ""
	# Les têtes sur la ligne suivante : la puce reste alignée sur le texte
	return tr("ETHQ_PROPRIETAIRE") + "\n" + tetes.strip_edges()
