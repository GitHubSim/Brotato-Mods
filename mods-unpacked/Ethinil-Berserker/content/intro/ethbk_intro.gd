extends "res://mods-unpacked/Ethinil-Interlude/content/ethin_interlude.gd"

# =============================================================================
#  L'INTRO DE LA QUÊTE DE LA HACHE-DÉMON : la patate trouve la Faucheuse
#  d'âmes, la hache la soumet. Juste avant la vague 1, seulement si un
#  joueur porte la hache-démon (quête acceptée), encore maudite.
#  Les étapes et leurs réglages : ethbk_intro.tres (Inspecteur).
# =============================================================================

const ETHBK_EVOLUTION_INTRO = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")


func peut_jouer(vague: int) -> bool:
	return .peut_jouer(vague) and ethbk_porteur() >= 0


# En coop : c'est le porteur de la hache-démon qui parle, pas forcément le
# joueur 1 (plusieurs porteurs : le premier)
func joueur_qui_parle() -> int:
	return int(max(0, ethbk_porteur()))


# Le premier joueur qui porte la hache-démon encore maudite (-1 : personne)
static func ethbk_porteur() -> int:
	for p in RunData.get_player_count():
		if ETHBK_EVOLUTION_INTRO.hache(p) != null and not ETHBK_EVOLUTION_INTRO.etat(p).dernier:
			return p
	return -1
