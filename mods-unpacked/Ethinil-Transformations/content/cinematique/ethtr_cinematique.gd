extends Resource

# =============================================================================
#  Cinématique (bibliothèque Transformations) : la « recette » de mise en
#  scène, réglée dans l'Inspecteur. Le nœud qui la JOUE est
#  ethtr_lecteur_cinematique.gd : la recette ne bouge pas, le lecteur si.
#
#  Déroulé : pendant « durée », les couches s'animent ; à « Switch Point » (0.7 =
#  70 % de la cinématique) c'est le moment fort : l'apparence change (visage
#  transformé) et les couches qui le veulent réagissent (gerbe d'étincelles).
# =============================================================================

# Fige le jeu pendant la cinématique (ennemis, balles, chrono)
export(bool) var pause = true

# Durées, en secondes
export(float) var long_duration = 3.0
export(float) var short_duration = 1.0

# Quand jouer la version longue (sinon : courte)
export(int, "First transformation of the run", "First wave", "Always", "Never") var long_version = 0

# Le moment fort, de 0 (début) à 1 (fin)
export(float, 0.0, 1.0) var switch_point = 0.7

# Jingle (vide = pas de son). Joué en entier, même en version courte.
export(AudioStream) var jingle = null
# Quand le jingle démarre, en part de la cinématique (0 = tout de suite,
# 0,35 = à 35 % : pour caler un son sur une image précise de l'animation)
export(float, 0.0, 1.0) var jingle_at = 0.0
# Volume du jingle, en décibels (0 = tel quel ; +1,4 dB ≈ 10 % plus fort à
# l'oreille ; +6 dB ≈ 2 fois plus d'amplitude). Le réglage « Effets » du
# joueur s'applique par-dessus.
export(float, -20.0, 12.0) var jingle_volume_db = 0.0

# Le fond : une pile de couches (.tres), de la 1re à la dernière.
# Leur ordre d'affichage dépend de leur réglage « Z Index ».
export(Array, Resource) var layers = []

# Ce que fait la patate elle-même (un .tres d'animation ; vide = rien)
export(Resource) var potato_animation = null

# Ordre d'affichage de la patate pendant la cinématique (devant les couches
# dont le Z Index est plus petit). Ses armes restent à leur place, dessous.
export(int) var potato_z = 100
