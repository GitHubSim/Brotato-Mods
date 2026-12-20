extends Node

# =============================================================================
#  ÉTAPE (modèle de base du nœud) : ce qui se passe à l'écran.
#  Le lecteur remplit les 3 variables, ajoute le nœud à la scène (_ready
#  démarre l'étape), et le supprime quand elle appelle terminer().
# =============================================================================

signal finie

var recette = null   # les réglages
var main = null      # la scène de combat du jeu
var lecteur = null   # lecteur.ecran, lecteur.camera

var _cadre: Control = null


func terminer() -> void:
	emit_signal("finie")


# Appui court sur le bouton de validation : à réécrire si l'étape s'en sert
func appui() -> void:
	pass


# true = dure aussi longtemps que les autres étapes du groupe
func accompagne() -> bool:
	return false


# Où ranger ce qu'on affiche : un conteneur plein écran, supprimé avec l'étape
func cadre() -> Control:
	if _cadre == null:
		_cadre = Control.new()
		_cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cadre.rect_size = lecteur.ecran.taille
		lecteur.ecran.add_child(_cadre)
	return _cadre


func jouer_son(son: AudioStream) -> void:
	if son == null:
		return
	if "loop" in son:
		son.loop = false
	var haut_parleur = AudioStreamPlayer.new()
	haut_parleur.stream = son
	haut_parleur.bus = "Sound"   # suit le réglage de volume des effets
	# Rangé dans le lecteur : le son finit même si l'étape est déjà passée
	lecteur.add_child(haut_parleur)
	haut_parleur.connect("finished", haut_parleur, "queue_free")
	haut_parleur.play()


func _exit_tree() -> void:
	if _cadre != null and is_instance_valid(_cadre):
		_cadre.queue_free()
