extends Resource

# =============================================================================
#  Lévitation : pendant que la jauge se remplit (déclencheur « en charge »,
#  ex. Concentration immobile), les matériaux autour de la patate s'élèvent
#  chacun à leur rythme, puis filent vers elle une fois assez haut (ils sont
#  alors ramassés normalement). Si elle bouge ou prend un coup, tout ce qui
#  est en l'air retombe à sa place. Une petite ombre reste au sol.
#
#  À brancher dans la case « Levitation » d'une transformation. Preset :
#  presets/levitation/ethtr_preset_levitation.tres
#
#  ZONE : la portée de ramassage du jeu est un cercle de 150 px, agrandi par
#  la stat « Portée de ramassage ». Ici :
#    - « Lock Pickup Range » coché : la portée NORMALE du perso reste à 150 px
#      quoi qu'il arrive ;
#    - la zone de lévitation = 150 × (1 + Portée de ramassage %) × le
#      multiplicateur du palier atteint (« Radius Per Tier », 1re case =
#      palier 0). La stat agrandit donc la lévitation au lieu du ramassage.
#
#  Pendant qu'il vole, un matériau n'est attrapable par RIEN (ni la patate,
#  ni le Lootworm) : il est rendu « non détectable » (monitorable = false).
#
#  Unity : un script qui parcourt les pickups de la scène et anime leur
#  sprite enfant, sans toucher à leur collider tant qu'ils volent.
# =============================================================================

export(bool) var lock_pickup_range = true
export(Array, float) var radius_per_tier = [1.333, 1.5, 1.667, 1.833, 2.0, 2.167, 2.333]
# Coché : on ajoute à la zone la portée de l'arme du joueur qui tape le plus
# loin (sa « Max Range »). La zone dépasse donc toujours ce que la patate
# peut frapper : elle soulève les matériaux avant de les
# atteindre avec ses armes.
export(bool) var add_weapon_range = false
# Coché : les consommables (fruits, fruits de mutation, caisses…) lévitent et
# sont récoltés comme les matériaux
export(bool) var lift_consumables = false

# Hauteur (pixels) à laquelle le matériau est récolté
export(float) var lift_height = 70.0
# Vitesse de montée : au hasard entre ces deux valeurs (pixels / seconde)
export(float) var speed_min = 14.0
export(float) var speed_max = 40.0
# Délai avant de décoller : au hasard entre 0 et cette valeur (secondes)
export(float) var delay_max = 2.5
# Vitesse de chute (pixels / seconde)
export(float) var fall_speed = 260.0
# Petit balancement en l'air (pixels)
export(float) var float_amount = 2.0
# Taille de l'image une fois en haut (1 = ne rétrécit pas ; 0,6 = 60 %) :
# matériaux et consommables rapetissent en s'élevant, comme s'ils
# s'éloignaient vers le ciel
export(float, 0.1, 1.0) var scale_at_top = 0.6

# Ombre au sol (ellipse) : demi-largeur au sol, taille mini en haut, couleur
export(float) var shadow_size = 13.0
export(float, 0.0, 1.0) var shadow_min = 0.25
export(Color) var shadow_color = Color(0, 0, 0, 0.45)


const NOEUD = preload("res://mods-unpacked/Ethinil-Transformations/content/levitation/ethtr_levitation_noeud.gd")


func creer(main, player_index: int, joueur) -> void:
	var n = NOEUD.new()
	n.init(main, player_index, self, joueur)
	# Rangé juste AVANT le conteneur des matériaux : les ombres passent dessous
	var conteneur = main.get("_materials_container")
	if conteneur != null and conteneur.get_parent() != null:
		var parent = conteneur.get_parent()
		parent.add_child(n)
		parent.move_child(n, conteneur.get_index())
	else:
		main.add_child(n)


func multiplicateur(palier: int) -> float:
	if radius_per_tier.empty():
		return 1.0
	return radius_per_tier[int(clamp(palier, 0, radius_per_tier.size() - 1))]
