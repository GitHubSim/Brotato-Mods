extends Resource

# =============================================================================
#  Aura de charge : une aura animée autour de la patate pendant que la jauge
#  se remplit (ex. le Super Guerrier qui se concentre).
#
#  À brancher dans la case « Aura » d'une transformation
#  (ethtr_effet_transformation.gd). Le plus simple : le preset prêt à
#  l'emploi presets/aura/ethtr_preset_aura_ki.tres. Le moteur crée l'aura
#  sur chaque patate au début de la vague.
#
#  Elle est faite de 4 ÉLÉMENTS, chacun avec sa case à cocher :
#    - Flames    : flammes qui montent en cône (derrière ET devant la patate)
#    - Sparks    : flammèches qui s'envolent
#    - Wave      : onde qui pulse autour
#    - Lightning : petits éclairs qui crépitent
#
#  COULEUR : le jeu teinte l'aura
#    - de la couleur du palier ATTEINT (case « Aura Color » du palier, ou à
#      défaut sa « Color ») si « Follow Tier Color » est coché ;
#    - sinon, ou avant le 1er palier : « Base Color ».
#
#  Les images sont des PLANCHES : « Frames » images côte à côte, dessinées
#  en BLANC (c'est ce qui permet de les teinter de n'importe quelle couleur).
#  Les planches « … Core » (cœur lumineux) ne sont jamais teintées : le
#  blanc reste blanc, comme les reflets de la jauge SEGMENTS. Pour une aura
#  d'un autre style, il suffit de dessiner d'autres planches.
#
#  CONTOUR : un palier peut demander un contour (« Aura Outline Color ») :
#  une copie un peu plus grande des images teintées, derrière, dans cette
#  couleur. Pour les auras sombres, qu'on perdrait sur un fond sombre.
#
#  Unity : un ParticleSystem pré-rendu en sprite sheet, dont on change la
#  couleur (startColor) et l'opacité selon l'état du personnage.
# =============================================================================

# --- Les éléments -------------------------------------------------------------

export(bool) var flames = true
export(bool) var sparks = true
export(bool) var wave = true
export(bool) var lightning = true

# --- Couleur ------------------------------------------------------------------

export(Color) var base_color = Color(0.92, 0.94, 1.0, 1.0)
export(bool) var follow_tier_color = true

# --- Quand ? ------------------------------------------------------------------

# While Charging : seulement quand la jauge se remplit (Concentration :
# immobile et pas encore pleine). Always : pendant toute la vague.
export(int, "While charging", "Always") var visible_when = 0
# L'aura grandit avec la jauge : de « Min Intensity » (jauge vide) à 1
# (jauge pleine). Décoché = toujours à fond.
export(bool) var grow_with_gauge = true
export(float, 0.0, 1.0) var min_intensity = 0.2
# Taille de l'aura jauge vide (1 = pleine taille). La taille dépend aussi du
# palier atteint (case « Aura Size » du palier).
export(float, 0.1, 1.0) var min_scale = 0.85
# Vitesse d'apparition / disparition (par seconde)
export(float) var fade_speed = 4.0
# Opacité générale de l'aura (1 = opaque, 0,5 = à moitié transparente).
# S'applique à tout : flammes, cœurs blancs, éclairs, contour.
export(float, 0.0, 1.0) var opacity = 1.0

# --- Images (planches blanches) ------------------------------------------------

export(int, 1, 64) var frames = 8
export(float) var fps = 11.0
# Le centre des images est posé sur le centre de la patate, décalé de :
export(Vector2) var offset = Vector2(0, -10)
export(float) var size = 1.0

export(Texture) var flames_behind = null
export(Texture) var flames_behind_core = null
export(Texture) var flames_front = null
export(Texture) var flames_front_core = null
export(Texture) var sparks_image = null
export(Texture) var wave_image = null
export(Texture) var lightning_image = null
export(Texture) var lightning_core = null


const NOEUD = preload("res://mods-unpacked/Ethinil-Transformations/content/aura/ethtr_aura_noeud.gd")


# Crée l'aura sur la patate « joueur », en deux nœuds :
#   - DERRIÈRE : 1er enfant du nœud d'animation, dessiné avant le corps ;
#   - DEVANT : dernier enfant, dessiné après les calques d'apparence.
# Chaque image : [texture, teintée ?]. L'ordre = l'ordre de dessin.
func creer(main, player_index: int, joueur) -> void:
	var anim = joueur.get("_animation_node")
	if anim == null:
		anim = joueur
	var derriere = []
	var devant = []
	if wave:
		derriere.append([wave_image, true])
	if flames:
		derriere.append([flames_behind, true])
		derriere.append([flames_behind_core, false])
	if sparks:
		derriere.append([sparks_image, true])
	if flames:
		devant.append([flames_front, true])
		devant.append([flames_front_core, false])
	if lightning:
		devant.append([lightning_image, true])
		devant.append([lightning_core, false])

	if not derriere.empty():
		var n = NOEUD.new()
		n.init(main, player_index, self, derriere, true)
		anim.add_child(n)
		anim.move_child(n, 0)
	if not devant.empty():
		var n = NOEUD.new()
		n.init(main, player_index, self, devant)
		anim.add_child(n)


# Couleur à donner aux images teintées : « Aura Color » du palier atteint
# s'il en a une, sinon sa « Color », sinon « Base Color »
func couleur(main, player_index: int) -> Color:
	if not follow_tier_color:
		return base_color
	var palier = main.ethtr_palier_atteint(player_index)
	if palier != null and palier.get("aura_color") != null and palier.aura_color.a > 0.0:
		return palier.aura_color
	return main.ethtr_couleur_actuelle(player_index, base_color)


# Contour du palier atteint : [couleur, taille]. Couleur d'alpha 0 = aucun.
func contour(main, player_index: int) -> Array:
	var palier = main.ethtr_palier_atteint(player_index)
	if palier != null and palier.get("aura_outline_color") != null:
		return [palier.aura_outline_color, palier.aura_outline_size]
	return [Color(1, 1, 1, 0), 1.0]


# Taille due au palier atteint (« Aura Size » du palier ; 1 au palier 0)
func taille_palier(main, player_index: int) -> float:
	var palier = main.ethtr_palier_atteint(player_index)
	if palier != null and palier.get("aura_size") != null:
		return palier.aura_size
	return 1.0
