extends "res://entities/units/neutral/neutral.gd"

# =============================================================================
#  Arbres (bibliothèque Transformations) : quand un arbre tombe, le moteur
#  prévient les déclencheurs du joueur qui l'a abattu (événement « arbre »,
#  ex. « Seconds Per Tree » de la jauge de temps : la lune du Loup-garou).
#
#  Même méthode que le mod Quests (extensions/neutral.gd) :
#    - le jeu ne dit pas QUI a abattu l'arbre quand il meurt : on le lit
#      dans le coup (args.hitbox.from) ;
#    - un arbre tué par ses PV ne meurt pas tout de suite (call_deferred
#      « die ») : on regarde aussi « _pending_die » (« mort annoncée »).
#  En solo : toujours le joueur 1.
#
#  Fonction ORDINAIRE : on appelle la version du jeu avec le point.
# =============================================================================


func take_damage(value: int, args: TakeDamageArgs) -> Array:
	var etait_mort = dead or _pending_die
	var result = .take_damage(value, args)
	if (dead or _pending_die) and not etait_mort:
		var p = -1
		if args.hitbox and is_instance_valid(args.hitbox) and args.hitbox.from is Object and "player_index" in args.hitbox.from:
			p = args.hitbox.from.player_index
		if p < 0 and not RunData.is_coop_run:
			p = 0
		if p >= 0 and is_inside_tree():
			var scene = get_tree().current_scene
			if scene != null and scene.has_method("ethtr_signaler_arbre"):
				scene.ethtr_signaler_arbre(p)
	return result
