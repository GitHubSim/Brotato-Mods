extends "res://entities/units/neutral/neutral.gd"

# =============================================================================
#  Arbres (mod Ethinil-Quests) : compte l'arbre abattu pour la quête du
#  joueur qui a donné le dernier coup. Le jeu ne dit pas QUI a abattu
#  l'arbre quand il meurt : on le lit donc dans le coup (args.hitbox.from),
#  juste avant. En solo : toujours le joueur 1.
#  Fonction ORDINAIRE : on appelle la version du jeu avec le point.
#
#  Correctif du 13/12 : un arbre tué par ses PV (10 + 5 par vague) ne
#  meurt PAS tout de suite. unit.gd fait « call_deferred("die") » et lève
#  seulement le drapeau « _pending_die » ; « dead » ne passe à vrai qu'à la
#  fin de l'image. On testait « dead » juste après le coup : il était
#  encore faux, l'arbre n'était jamais compté. Seuls les arbres abattus
#  au nombre de coups (die() appelé directement) comptaient.
#  On regarde donc aussi « _pending_die » (« mort annoncée »).
# =============================================================================

const ETHQ_SUIVI = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_suivi.gd")
const ETHQ_OBJECTIF = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_effet_objectif.gd")


func take_damage(value: int, args: TakeDamageArgs) -> Array:
	var etait_mort = dead or _pending_die
	var result = .take_damage(value, args)
	if (dead or _pending_die) and not etait_mort:
		var p = -1
		if args.hitbox and is_instance_valid(args.hitbox) and args.hitbox.from is Object and "player_index" in args.hitbox.from:
			p = args.hitbox.from.player_index
		if p < 0 and not RunData.is_coop_run:
			p = 0
		if p >= 0:
			ETHQ_SUIVI.avancer(p, ETHQ_OBJECTIF.Objective.DESTROY_TREES, 1, self)
	return result
