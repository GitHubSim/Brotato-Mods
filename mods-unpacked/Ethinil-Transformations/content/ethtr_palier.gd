extends Resource

# =============================================================================
#  Palier (bibliothèque Transformations) : un niveau d'une transformation à
#  PALIERS (case « Tiers » de l'effet Transformation). Le perso monte d'un
#  palier à chaque fois que le « Trigger » du palier suivant se déclenche,
#  et garde le palier atteint jusqu'à la fin de la partie.
#
#  En montant au palier N, les effets de forme du palier N-1 sont retirés et
#  ceux du palier N appliqués : chaque palier décrit donc TOUT ce qu'il donne
#  (ex. palier 3 = +30 %, pas +10 % de plus).
#
#  Paliers qu'on QUITTE (25/11) : si « Return Trigger » est rempli, le perso
#  quitte ce palier quand il se déclenche, et va là où dit « Then Tier »
#  (0 = forme humaine, N = palier N, sans passer par son Trigger). Exemple,
#  le Berserker : palier 1 Rage (Return Trigger = jauge vide, Then Tier = 2),
#  palier 2 Fatigue (Return Trigger = 5 s, Then Tier = 0). Revenu en forme
#  humaine, c'est de nouveau le Trigger du palier 1 qu'on écoute.
#  « Return Trigger » vide = le palier est gardé pour toujours (Super Guerrier).
# =============================================================================

export(String) var tier_name = ""
# Couleur du palier : chrono, et jauge de l'indicateur quand on y va
export(Color) var color = Color(1, 1, 1, 1)
# Ce qui fait monter À CE palier (ex. une Concentration de 20 s)
export(Resource) var trigger = null
export(Array, Resource) var form_effects = []
# Visage de ce palier : même rang que « Face Human Form » de l'effet.
# Une case vide = on garde l'image du palier d'avant.
export(Array, Texture) var face = []
# Cinématique de ce palier (vide = celle de l'effet, ou aucune)
export(Resource) var cinematic = null

# --- Quitter ce palier (facultatif) ---------------------------------------------

# Ce qui fait QUITTER ce palier (même famille de .tres que « Trigger »).
# Vide = on garde ce palier (comportement des paliers du Super Guerrier).
export(Resource) var return_trigger = null
# Où l'on va en le quittant : 0 = forme humaine, N = palier N (directement)
export(int, 0, 20) var then_tier = 0
# false = à la fin de la vague on revient à la forme humaine (la vague
# suivante commence sans ce palier). true = gardé d'une vague à l'autre.
export(bool) var keep_between_waves = true

# --- Aura (facultatif) ----------------------------------------------------------

# Couleur de l'aura de charge pour ce palier (alpha 0 = « Color » du palier).
# Utile quand la couleur des cheveux ne se voit pas en aura (ex. un gris clair
# qu'on veut plutôt sombre, comme une fumée).
export(Color) var aura_color = Color(1, 1, 1, 0)
# Taille de l'aura une fois ce palier atteint (1 = taille du preset)
export(float) var aura_size = 1.0
# Contour de l'aura (alpha 0 = pas de contour). Une copie un peu plus grande
# de l'aura, dessinée DERRIÈRE elle dans cette couleur : une aura sombre
# (fumée noire) reste lisible même sur un fond sombre ou gris.
export(Color) var aura_outline_color = Color(1, 1, 1, 0)
# Taille du contour par rapport à l'aura (1,15 = 15 % plus grand)
export(float, 1.0, 2.0) var aura_outline_size = 1.15


# hors_boutique = true : seulement les effets de forme qui NE restent PAS
# pendant la boutique (garde_en_boutique() faux). Sert aux paliers gardés
# d'une vague à l'autre : en quittant la vague on ne retire que ceux-là, et
# au début de la suivante on ne remet que ceux-là (les autres sont restés).
func formes_appliquer(player_index: int, joueur, hors_boutique: bool = false) -> void:
	for forme in form_effects:
		if forme != null and not (hors_boutique and forme.garde_en_boutique()):
			forme.appliquer(player_index, joueur)


func formes_retirer(player_index: int, joueur, hors_boutique: bool = false) -> void:
	for i in range(form_effects.size() - 1, -1, -1):
		var forme = form_effects[i]
		if forme != null and not (hors_boutique and forme.garde_en_boutique()):
			forme.retirer(player_index, joueur)
