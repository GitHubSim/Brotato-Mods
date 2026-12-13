extends "res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_texte.gd"

# =============================================================================
#  Effet « Téléportation éclair » du Super Guerrier.
#
#  Posé dans les Effects du personnage, il fait DEUX choses :
#    - comme un effet Texte : il affiche sa ligne sur la fiche (Text Key) ;
#    - il garde tous les RÉGLAGES de la téléportation (ci-dessous), que
#      l'extension main.gd du mod lit au début de chaque vague pour créer le
#      nœud qui fait le travail (ethsg_teleportation_noeud.gd).
#
#  Quand le joueur ESQUIVE un coup : il disparaît dans des traits de lumière
#  et réapparaît à l'endroit le plus sûr trouvé autour de lui.
#
#  Le choix de l'endroit :
#    1. on tire « Candidates » points au hasard, à une distance entre « Min
#       Distance » et « Max Distance » du joueur (dans l'arène) ;
#    2. pour chacun : « danger » = distance au monstre le plus proche ;
#    3. un point à moins de « Wall Distance » d'un bord perd « Wall Penalty »
#       pixels de sécurité (on préfère éviter les murs) ;
#    4. on prend le point qui a le meilleur score… SAUF si aucun point loin
#       des murs n'a au moins « Danger Distance » de marge : là on ignore le
#       malus et on prend vraiment le plus sûr, mur ou pas.
# =============================================================================

# --- Règles ---
# Secondes minimum entre deux téléportations (une esquive pendant ce délai
# reste une esquive normale)
export(float) var cooldown = 1.0
export(float) var min_distance = 250.0
export(float) var max_distance = 450.0
export(int) var candidates = 10
# Distance d'un bord en dessous de laquelle un point « touche le mur »
# (200 = la même zone que « Aura à l'étroit »)
export(float) var wall_distance = 200.0
# Pixels de sécurité retirés à un point près d'un mur
export(float) var wall_penalty = 150.0
# En dessous de cette distance au monstre le plus proche, un point est jugé
# trop dangereux (voir l'étape 4 plus haut)
export(float) var danger_distance = 120.0
# Marge gardée entre la destination et le bord de l'arène (pour ne jamais
# atterrir dans le décor)
export(float) var arena_margin = 60.0

# --- Son ---
export(Resource) var sound
export(float) var sound_volume = 0.0
# Variation du pitch : 0,1 = entre 90 % et 110 % (le son change un peu à
# chaque fois ; pitch_scale change aussi un peu sa vitesse)
export(float, 0.0, 0.5) var pitch_variation = 0.1
# Le volume baisse au hasard de 0 à ce nombre de dB
export(float) var volume_variation = 2.0

# --- Traits de lumière ---
# Couleur : celle des cheveux actuels (palier atteint), « Base Color » avant
# le premier palier
export(Color) var base_color = Color(0, 0, 0, 1)
export(int) var streak_count = 8
export(float) var streak_min_length = 25.0
export(float) var streak_max_length = 75.0
export(float) var streak_min_width = 1.5
export(float) var streak_max_width = 3.5
# Chaque trait glisse de cette distance, vers le haut OU vers le bas (tiré
# au hasard) : 0 = traits fixes
export(float) var streak_move_distance = 20.0
# Étalement des traits autour du centre de la patate (x = largeur, y = hauteur)
export(Vector2) var streak_spread = Vector2(22, 30)
# Le trait fin au centre de chaque trait (true = blanc, false = tout de la
# couleur des cheveux)
export(bool) var white_core = true
# Durée des traits au départ et à l'arrivée (secondes)
export(float) var vanish_time = 0.28
export(float) var appear_time = 0.2
# Secondes pendant lesquelles la patate est invisible ; elle réapparaît
# ensuite avec le flash blanc du jeu (celui des coups reçus). Les traits
# d'arrivée commencent « Appear Time » avant.
export(float) var hidden_time = 0.3


static func get_id() -> String:
	return "ethsg_teleportation"
