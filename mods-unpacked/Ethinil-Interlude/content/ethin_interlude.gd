extends Resource

# =============================================================================
#  UN INTERLUDE : quand il se joue, et la liste de ses étapes, dans l'ordre.
#  Tout se règle dans l'Inspecteur. (Unity : un ScriptableObject.)
# =============================================================================

# La vague qu'il précède : 20 = après la boutique de la vague 19, juste
# avant que la vague 20 commence
export(int, 1, 100) var before_wave = 2

# Décoché : juste un moment en plus, puis la vague commence.
# Coché : c'est une vague EN PLUS, sans ennemis, comme avec le Sablier. À la
# fin : Récolte, effets de fin de vague des personnages, améliorations. La
# vague prévue se joue ensuite. (À partir de la vague 2.)
export(bool) var counts_as_wave = false

# Seulement si « Counts As Wave » est coché.
# Coché : la boutique s'ouvre avant la vague prévue.
# Décoché : on enchaîne directement avec la vague prévue.
export(bool) var shop_after = true

# Le temps laissé au jeu pour poser le décor, en secondes : le personnage, la
# caméra, les tourelles… Avant la vague 1, mettre plus (≈ 1) : le personnage
# tombe du ciel (sauf avec « Skip Landing »).
export(float, 0.0, 5.0) var start_delay = 0.2

# Vague 1 seulement. Coché : pas d'arrivée en parachute, le personnage est
# déjà là, debout. Pour une intro qui commence par le montrer marcher.
export(bool) var skip_landing = false

# Le rejouer quand on utilise « Réessayer la vague » ?
export(bool) var replay_on_retry = false

# Coché : en coop, seul le joueur qui parle (joueur_qui_parle()) est à
# l'écran pendant l'interlude ; les autres sont cachés et figés, puis
# reviennent à la fin. Pour une quête qui ne concerne qu'un joueur.
export(bool) var only_speaker_visible = false

# Hauteur de chaque barre noire, en part de l'écran (0.14 = 14 %)
export(float, 0.05, 0.4) var bar_height = 0.14
# Temps que mettent les barres pour entrer (et pour sortir), en secondes
export(float, 0.1, 5.0) var bar_seconds = 0.7

# Les étapes (.tres), jouées de la 1re à la dernière
export(Array, Resource) var steps = []


# Pour une condition spéciale (un certain perso, une gemme trouvée…) : faire
# un script qui hérite de celui-ci et réécrire cette fonction, par exemple
#     return .peut_jouer(vague) and ma_condition
func peut_jouer(vague: int) -> bool:
	return vague == before_wave and not steps.empty()


# Le joueur dont le personnage parle (répliques « Current Player » et {perso}
# dans les textes). 0 = le joueur 1. À réécrire pour une quête : en coop,
# c'est celui qui l'a acceptée qui doit parler.
func joueur_qui_parle() -> int:
	return 0


func est_une_vague() -> bool:
	# Avant la vague 1, il n'y a pas de « vague d'avant » où revenir
	return counts_as_wave and before_wave >= 2
