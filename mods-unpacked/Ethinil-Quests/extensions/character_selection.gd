extends "res://ui/menus/run/character_selection.gd"

# =============================================================================
#  Choix du perso : quand le jeu veut passer à l'écran suivant (le choix de
#  l'arme, ou du Danger pour un perso sans arme), on passe d'abord par le
#  choix de la QUÊTE (content/ui/ethq_choix_quete.tscn), en retenant
#  l'écran que le jeu voulait ouvrir : la quête y ira ensuite.
#  Fonction ORDINAIRE : on appelle la version du jeu avec le point.
# =============================================================================

const ETHQ_ECRAN = "res://mods-unpacked/Ethinil-Quests/content/ui/ethq_choix_quete.tscn"


func _change_scene(path: String) -> void:
	if path == MenuData.weapon_selection_scene or path == MenuData.difficulty_selection_scene:
		RunData.set_meta("ethq_suite", path)
		path = ETHQ_ECRAN
	._change_scene(path)
