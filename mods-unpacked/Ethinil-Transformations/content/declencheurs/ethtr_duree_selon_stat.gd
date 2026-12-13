extends Resource

# =============================================================================
#  Valeur selon une stat (bibliothèque Transformations)
#  (nom du fichier historique : « durée selon une stat »)
#
#  Un nombre qui dépend d'une stat du joueur : « Value At 0 » quand la stat
#  vaut 0 (ou moins), « Value At 100 » quand elle vaut 100 (ou plus), et
#  entre les deux en ligne droite. La stat est lue avec son plafond (ex. le
#  plafond de critique).
#
#  « Step » : par paliers au lieu d'en continu. La stat est d'abord
#  arrondie VERS LE BAS au multiple de Step : avec Step = 25, de 0 à 24 %
#  on a la valeur de 0 %, de 25 à 49 % celle de 25 %, etc.
#  Exemple : 4 -> 8 avec Step 25 donne 4, 5, 6, 7, 8 (des nombres entiers,
#  pratique pour un nombre de cases).
#
#  À poser dans :
#    Jauge de kills (mode Drain) -> « Drain Seconds By Stat »   (une durée)
#    Jauge de kills (mode Fill)  -> « Kills To Fill By Stat »   (des kills)
#    Jauge de temps              -> « Seconds Per Step By Stat » (une durée)
#    Indicateur (mode SEGMENTS)  -> « Segment Count By Stat »   (des cases)
#  Vide = la valeur fixe du réglage d'à côté.
#
#  Exemple (le Berserker) : stat_crit_chance, Step 25 :
#    rage 4 -> 8 s, 4 -> 8 cases, 40 -> 80 kills, fatigue 10 -> 5 s.
# =============================================================================

# Nom de la stat du jeu (stat_crit_chance, stat_luck, stat_dodge…)
export(String) var stat = "stat_crit_chance"
# Valeur quand la stat vaut 0 (ou moins)
export(float) var value_at_0 = 4.0
# Valeur quand la stat vaut 100 (ou plus)
export(float) var value_at_100 = 8.0
# Paliers : la stat est arrondie vers le bas au multiple de Step
# (25 = paliers de 25 %). 0 = en continu.
export(float) var step = 0.0


# BORNES (27/11) : « Use Limits » cochée = la valeur ne descend jamais sous
# « Min Value » ni ne monte au-dessus de « Max Value ». Utile pour avoir
# moins de paliers que la stat n'en donne : ex. rage 2 -> 6 avec Step 25
# donne 2, 3, 4, 5, 6 ; avec Max Value 5 : 2, 3, 4, 5, 5 (4 paliers).
# STATS NÉGATIVES (13/12) : « Allow Negative » cochée = la ligne droite
# continue sous 0 au lieu de s'arrêter à « Value At 0 ». Ex. (Magical Girl,
# stat_speed, 0 -> 50, Step 2) : +4 Vitesse = 2 s plus tôt, -6 = 3 s plus
# tard. Les paliers sont comptés vers 0 : -5 avec Step 2 compte comme -4.
export(bool) var allow_negative = false

export(bool) var use_limits = false
export(float) var min_value = 0.0
export(float) var max_value = 100.0


func valeur(player_index: int) -> float:
	var s = Utils.get_capped_stat(Keys.generate_hash(stat), player_index)
	if step > 0.0:
		# Paliers comptés vers 0 (pareil que « vers le bas » pour une stat
		# positive ; -5 avec Step 2 donne -4)
		s = sign(s) * floor(abs(s) / step) * step
	var t = s / 100.0
	if allow_negative:
		t = min(t, 1.0)
	else:
		t = clamp(t, 0.0, 1.0)
	var v = lerp(value_at_0, value_at_100, t)
	if use_limits:
		v = clamp(v, min_value, max_value)
	return v
