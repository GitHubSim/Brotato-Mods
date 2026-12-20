extends Resource

# =============================================================================
#  ÉTAPE (modèle de base) : les réglages communs à toutes les étapes.
#
#  Pour créer une sorte d'étape (puzzle, boss…) :
#    1. un script qui hérite de celui-ci : les RÉGLAGES (la recette) ;
#    2. un script qui hérite de ethin_etape_noeud.gd : ce qui se PASSE ;
#    3. creer_noeud() fabrique ce nœud.
# =============================================================================

# Coché : tout le jeu est figé (pause). Décoché : les personnages peuvent
# bouger, mais la vague ne commence pas.
export(bool) var freeze_game = true
# Les barres noires en haut et en bas (elles cachent l'interface du jeu)
export(bool) var show_bars = true
# Se joue EN MÊME TEMPS que l'étape suivante (ex. la caméra glisse pendant
# qu'une phrase s'affiche)
export(bool) var play_with_next = false
# Le joueur peut la passer (garder le bouton de validation appuyé)
export(bool) var can_skip = true
# Décoché : armes rangées pendant l'étape (ni tirs, ni mines posées)
export(bool) var allow_weapons = false


# Les étapes jouables ne figent jamais le jeu : elles réécrivent ceci
func veut_figer() -> bool:
	return freeze_game


# Un boss se combat avec ses armes : il réécrit ceci
func veut_armes() -> bool:
	return allow_weapons


# Un boss ne se passe pas : il réécrit ceci
func peut_passer() -> bool:
	return can_skip


# Appelée au tout début de l'interlude, pour toutes les étapes : poser sur la
# carte ce qu'on doit voir dès l'intro (les statues d'un puzzle…)
func installer(_lecteur) -> void:
	pass


# Appelée juste avant l'étape, pendant que les barres bougent (et dès la 1re
# image pour les premières étapes). Presque jamais utile.
func preparer(_lecteur) -> void:
	pass


# Appelée quand le joueur PASSE cette étape (appui long) sans la voir, ou
# l'arrête en cours : mettre directement l'état de fin (ex. un filtre à fond,
# une couleur changée), pour que la suite ne dépende pas d'une étape vue.
func sauter(_lecteur) -> void:
	pass


func creer_noeud() -> Node:
	return null
