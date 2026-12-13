extends Control

# =============================================================================
#  BARRE DE RÉPARATION de la fenêtre du mecha (de 0 à 100 %).
#
#  Dessinée en code (_draw) : 20 segments de 5 %, remplis en jaune ; un
#  trait blanc à chaque seuil de stade (10 / 30 / 60 / 100 %, les SEUILS de
#  ethmc_stades.gd) avec « MK1 », « MK2 »… au-dessus. Un stade atteint
#  s'écrit en jaune, les autres en gris.
#
#  « valeur » peut être un nombre à virgule : la fenêtre la fait monter en
#  douceur (comme la jauge), la barre suit.
# =============================================================================

const STADES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")

const SEGMENTS = 20
const ECART = 3.0              # vide entre deux segments (pixels)
const HAUTEUR_BARRE = 22.0
const HAUT_TEXTES = 32.0       # place réservée au-dessus pour « MK1 »…
# Police des « MK1 »… (une police du jeu, avec contour noir)
const POLICE = preload("res://resources/fonts/actual/base/font_26_outline.tres")

const COULEUR_FOND = Color(0.11, 0.11, 0.13)
const COULEUR_VIDE = Color(0.25, 0.25, 0.28)
const COULEUR_PLEIN = Color(1, 0.8, 0.15)
const COULEUR_SEUIL = Color(1, 1, 1, 0.9)
const COULEUR_ATTEINT = Color(1, 0.8, 0.15)
const COULEUR_PAS_ATTEINT = Color(0.6, 0.6, 0.6)

var valeur: float = 0.0 setget set_valeur


func _init() -> void:
	rect_min_size = Vector2(520, HAUT_TEXTES + HAUTEUR_BARRE + 4)
	mouse_filter = MOUSE_FILTER_IGNORE


func set_valeur(v: float) -> void:
	valeur = clamp(v, 0.0, 100.0)
	update()


func _draw() -> void:
	var largeur = rect_size.x
	var haut = HAUT_TEXTES
	draw_rect(Rect2(0, haut, largeur, HAUTEUR_BARRE), COULEUR_FOND)

	# Les segments : chacun est plein, vide, ou rempli en partie (celui où
	# se trouve la valeur)
	var l_seg = (largeur - ECART * (SEGMENTS + 1)) / SEGMENTS
	var par_seg = 100.0 / SEGMENTS
	for i in SEGMENTS:
		var x = ECART + i * (l_seg + ECART)
		var r = Rect2(x, haut + ECART, l_seg, HAUTEUR_BARRE - ECART * 2)
		draw_rect(r, COULEUR_VIDE)
		var part = clamp((valeur - i * par_seg) / par_seg, 0.0, 1.0)
		if part > 0.0:
			draw_rect(Rect2(r.position, Vector2(r.size.x * part, r.size.y)), COULEUR_PLEIN)

	# Les seuils des stades
	var police = POLICE
	for s in STADES.SEUILS.size():
		var seuil = STADES.SEUILS[s]
		var x = largeur * seuil / 100.0
		x = clamp(x, 1.0, largeur - 1.0)
		draw_line(Vector2(x, haut - 4), Vector2(x, haut + HAUTEUR_BARRE + 2), COULEUR_SEUIL, 2.0)
		var texte = "MK%d" % (s + 1)
		var l_texte = police.get_string_size(texte).x
		# Le texte est centré sur le trait, sans sortir de la barre
		var tx = clamp(x - l_texte / 2.0, 0.0, largeur - l_texte)
		var couleur = COULEUR_ATTEINT if valeur >= seuil else COULEUR_PAS_ATTEINT
		draw_string(police, Vector2(tx, haut - 8), texte, couleur)
