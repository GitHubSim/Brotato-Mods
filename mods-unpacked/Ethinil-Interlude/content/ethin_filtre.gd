extends Resource

# =============================================================================
#  UN FILTRE ET SES EFFETS : ce qu'on met sur l'image du jeu (le décor et les
#  personnages ; jamais l'interface, les menus ni les barres noires).
#
#  FILTRE : la couleur de l'image. UN SEUL à la fois (noir et blanc ET sépia,
#           ça n'a pas de sens).
#  EFFETS : ce qu'on pose par-dessus. Autant qu'on veut, avec ou sans filtre.
#           Chacun a une force : 0 = absent, 1 = à fond.
#
#  Se règle dans l'Inspecteur (clic droit > Nouvelle ressource > ce script),
#  puis se donne à une étape « changer de filtre » (ethin_changer_filtre.gd)
#  ou, depuis un autre mod, à ETHIN.poser_filtre().
#  (Unity : un profil de post-processing.)
# =============================================================================

# Nouvelles valeurs : TOUJOURS à la fin (un .tres garde le numéro, pas le nom)
enum Filter { NONE, BLACK_AND_WHITE, SEPIA, MEXICO, NIGHT, TINT }

export(Filter) var filter = Filter.NONE
# 1 = le filtre à fond ; 0,5 = à moitié mélangé aux vraies couleurs
export(float, 0.0, 1.0) var filter_strength = 1.0
# Pour TINT seulement : les couleurs de l'image sont multipliées par
# celle-ci (rouge pâle = l'écran rougit)
export(Color, RGB) var tint_color = Color(1.0, 0.75, 0.75)

# --- EFFETS (0 = absent) -------------------------------------------------------
# Vieux film : grain, rayures, poussières, image qui scintille, bords sombres
export(float, 0.0, 1.0) var film = 0.0
# Image qui bugue : couleurs décalées en permanence, et par rafales des bandes
# qui sautent et des blocs de pixels
export(float, 0.0, 1.0) var glitch = 0.0
# Sous l'eau : l'image ondule, bleuit, et des reflets de lumière dansent
export(float, 0.0, 1.0) var underwater = 0.0
# Bords de l'écran assombris
export(float, 0.0, 1.0) var vignette = 0.0
# Pluie : des traits qui tombent en biais (deux épaisseurs : près et loin), et
# l'image s'assombrit un peu
export(float, 0.0, 1.0) var rain = 0.0
# Neige : des flocons de trois tailles qui descendent en se balançant
export(float, 0.0, 1.0) var snow = 0.0
# Taches de sang sur les bords de l'écran, comme sur l'objectif d'une
# caméra. Plus c'est fort, plus elles sont grandes et rouges
export(float, 0.0, 1.0) var blood = 0.0
# Une image posée sur tout l'écran (étirée), avec sa transparence : un cadre,
# des taches, une vitre fêlée…
export(Texture) var image = null
export(float, 0.0, 1.0) var image_opacity = 1.0
