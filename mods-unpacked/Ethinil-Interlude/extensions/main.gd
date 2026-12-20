extends "res://main.gd"

# =============================================================================
#  La scène de combat (recréée à chaque vague). Quand elle est prête, s'il y
#  a un interlude avant cette vague, on crée le lecteur : c'est lui qui
#  retient la vague, joue les étapes, puis la laisse partir.
#
#  Godot 3 : le _ready du jeu est appelé tout seul, AVANT celui-ci. Ne pas
#  écrire ._ready(), sinon il tournerait deux fois.
# =============================================================================

const ETHIN_API = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")
const ETHIN_LECTEUR = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_lecteur.gd")

# Mis à true par le lecteur : pas de boutique à la fin de cette vague
var ethin_sans_boutique = false


func _ready() -> void:
	# Un filtre gardé (posé par un interlude ou un mod) : remis tel quel
	var filtre = ETHIN_API.filtre_actuel()
	if filtre != null:
		ETHIN_API.noeud_filtre(self, true).appliquer(filtre, 0.0)
	var interludes = ETHIN_API.a_jouer(RunData.current_wave, RunData.retries)
	if interludes.empty():
		return
	var lecteur = ETHIN_LECTEUR.new()
	lecteur.name = "EthinLecteur"
	lecteur.init(self, interludes)
	add_child(lecteur)


# Le jeu appelle cette fonction à la fin de la vague, APRÈS la Récolte et les
# améliorations, pour ouvrir la boutique. « Shop After » décoché : on fait ce
# que fait le bouton « Go » de la boutique, vague suivante et scène de combat.
# Si le jeu va ailleurs (fin de partie), on ne touche à rien.
# Fonction ordinaire : il FAUT appeler la version du jeu, avec le point.
func _change_scene(path: String) -> void:
	if ethin_sans_boutique and path == RunData.get_shop_scene_path():
		ethin_sans_boutique = false
		RunData.current_wave += 1
		path = MenuData.game_scene
	._change_scene(path)
