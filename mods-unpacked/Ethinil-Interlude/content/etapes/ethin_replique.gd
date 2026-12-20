extends Resource

# =============================================================================
#  UNE RÉPLIQUE d'un dialogue : qui parle, et ce qu'il dit.
#  Un monologue = un dialogue où une seule personne parle.
# =============================================================================

# Character : un perso du jeu ou d'un mod (case Character), son icône et son
#             nom traduit sont pris tout seuls
# Current Player : le personnage du joueur qui parle (le joueur 1, sauf si
#                  l'interlude en décide autrement : joueur_qui_parle())
# Custom : n'importe qui (une statue, une voix…) : Custom Name et Portrait
const ETHIN_PARLE = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")

enum Speaker { CHARACTER, CURRENT_PLAYER, CUSTOM }
enum Side { LEFT, RIGHT }

export(Speaker) var speaker = Speaker.CHARACTER
# Le fichier « …_data.tres » du personnage
export(Resource) var character = null
# Remplacent le nom et l'icône du personnage, s'ils sont remplis
export(String) var custom_name = ""
export(Texture) var portrait = null

# Ce qu'il dit : une clé de traduction (ou du texte direct, pour un essai)
export(String, MULTILINE) var text = ""
# De quel côté de l'écran
export(Side) var side = Side.LEFT
export(Color) var name_color = Color(1.0, 0.85, 0.4)
export(AudioStream) var sound = null


func _perso():
	if speaker == Speaker.CURRENT_PLAYER:
		return RunData.get_player_character(ETHIN_PARLE.joueur_qui_parle())
	if speaker == Speaker.CHARACTER:
		return character
	return null


func nom() -> String:
	if custom_name != "":
		return custom_name
	var perso = _perso()
	return perso.name if perso != null else ""


func image() -> Texture:
	if portrait != null:
		return portrait
	var perso = _perso()
	# get_icon() : la fonction du jeu, qui tient compte des apparences choisies
	return perso.get_icon() if perso != null else null
