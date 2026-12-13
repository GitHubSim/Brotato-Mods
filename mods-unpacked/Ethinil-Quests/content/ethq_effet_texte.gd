extends "res://items/global/effect.gd"

# =============================================================================
#  Une ligne de TEXTE dans la fiche d'une quête (ex. la citation, une
#  règle). Ne fait rien d'autre (« Key » vide : le jeu ne l'applique pas).
#  Astuce : le texte peut contenir une petite image, avec la balise des
#  RichTextLabel de Godot : [img]res://chemin/image.png[/img] (ex. la note
#  de musique d'« Intouchable », que la police du jeu n'a pas).
# =============================================================================


# Coché : la ligne n'apparaît qu'une fois la quête PRISE (dans l'inventaire).
# Sur l'écran du choix, la fiche reste courte et mystérieuse ; en partie,
# le survol de la quête montre la « version longue » (ex. les règles).
export(bool) var hidden_until_taken = false
# Facultatif : un effet du jeu dont on veut AFFICHER le texte ici, sans
# l'appliquer une 2e fois (ex. une Condition cachée de la quête, comme
# « -100 % de gains de Régénération »). Si rempli, il remplace Text Key.
export(Resource) var shown_effect = null


static func get_id() -> String:
	return "ethq_texte"


func get_text(player_index: int, _colored: bool = true) -> String:
	if hidden_until_taken and not _quete_prise(player_index):
		return ""   # texte vide = ligne cachée
	if shown_effect != null:
		if shown_effect.key_hash == Keys.empty_hash and shown_effect.key != "":
			shown_effect._generate_hashes()
		return shown_effect.get_text(player_index, _colored)
	return tr(text_key)


# Ce joueur a-t-il dans son inventaire une quête qui contient cette ligne ?
# (on regarde les objets, pas l'avancement : ça marche aussi après avoir
# repris une partie sauvegardée)
func _quete_prise(player_index: int) -> bool:
	if player_index < 0 or player_index >= RunData.players_data.size():
		return false
	for item in RunData.players_data[player_index].items:
		if item.has_method("accepte_perso") and item.effects.has(self):
			return true
	return false
