extends CanvasLayer

# =============================================================================
#  L'ÉCRAN : le calque commun à toutes les étapes. Il garde les barres noires
#  d'une étape à l'autre (sinon elles sortiraient et rentreraient sans arrêt).
#
#  CanvasLayer = un calque collé à l'écran, qui ne suit pas la caméra
#  (Unity : un Canvas en Screen Space - Overlay).
#  Tween = fait glisser une valeur d'un nombre à un autre (Unity : DOTween).
# =============================================================================

signal barres_pretes

const PETITE_POLICE = preload("res://resources/fonts/actual/base/font_26_outline.tres")

var duree_barres := 0.7
var taille := Vector2.ZERO       # la taille de l'écran
var hauteur_barre := 0.0

var _main = null
var _part := 0.14
var _barre_haut: ColorRect
var _barre_bas: ColorRect
var _aide: Label
var _tween: Tween
var _barres := false
var _barres_bougent := false
var _voile: ColorRect       # le fondu : un rectangle plein écran
var _voile_tween: Tween
var _voile_bouge := false


func init(main, part_barre: float, duree: float) -> void:
	_main = main
	_part = part_barre
	duree_barres = duree


func _ready() -> void:
	layer = 50   # devant l'interface du jeu (son calque est le 2)
	taille = get_viewport().get_visible_rect().size
	hauteur_barre = round(taille.y * _part)
	# Le voile d'abord : le 1er enfant est dessiné en premier, donc derrière
	# les images, les barres et les textes
	_voile = ColorRect.new()
	_voile.color = Color(0, 0, 0, 0)
	_voile.rect_size = taille
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_voile)
	# Elles commencent juste HORS de l'écran (l'axe y va vers le bas)
	_barre_haut = _creer_barre(-hauteur_barre)
	_barre_bas = _creer_barre(taille.y)
	_aide = creer_texte(self, PETITE_POLICE, Label.ALIGN_RIGHT)
	_aide.rect_position = Vector2(60, 0)
	_aide.rect_size = Vector2(taille.x - 120, hauteur_barre)
	_aide.text = tr("ETHIN_PASSER")
	_aide.hide()
	_tween = Tween.new()
	add_child(_tween)
	_tween.connect("tween_all_completed", self, "_sur_barres_pretes")
	_voile_tween = Tween.new()
	add_child(_voile_tween)
	_voile_tween.connect("tween_all_completed", self, "_sur_voile_pret")
	# Menu Pause ouvert pendant qu'on joue : on s'efface devant lui
	var _e = _main._pause_menu.connect("paused", self, "hide")
	_e = _main._pause_menu.connect("unpaused", self, "show")


func _sur_barres_pretes() -> void:
	_barres_bougent = false
	emit_signal("barres_pretes")


func _sur_voile_pret() -> void:
	_voile_bouge = false


func occupe() -> bool:
	return _barres_bougent or _voile_bouge


# Le fondu : « opacite » 1 = écran couvert, 0 = on voit le jeu
func voiler(couleur: Color, opacite: float, duree: float) -> void:
	# On garde l'opacité du moment, pour partir de là
	_voile.color = Color(couleur.r, couleur.g, couleur.b, _voile.color.a)
	_voile_tween.remove_all()
	_voile_bouge = false
	if is_equal_approx(_voile.color.a, opacite):
		return
	if duree <= 0.0:
		_voile.color.a = opacite
		return
	_voile_bouge = true
	_voile_tween.interpolate_property(_voile, "color:a", _voile.color.a, opacite, duree)
	_voile_tween.start()


func couleur_voile() -> Color:
	return _voile.color


# Fait entrer ou sortir les barres. Rend true s'il faut attendre le signal
# « barres_pretes », false si elles sont déjà à leur place.
func regler_barres(oui: bool) -> bool:
	if oui == _barres:
		return false
	_barres = oui
	_barres_bougent = true
	if oui:
		_main.get_node("UI/HUD").hide()
		_main.get_node("WorldUI").hide()
	else:
		# La fonction du jeu qui remontre l'interface
		_main._updatehidingHUD()
	_glisser(_barre_haut, 0.0 if oui else -hauteur_barre)
	_glisser(_barre_bas, taille.y - hauteur_barre if oui else taille.y)
	_tween.start()
	return true


func barres_visibles() -> bool:
	return _barres


# « Maintenir … : tout passer », qui s'éclaire pendant qu'on appuie
func montrer_aide(oui: bool, avancee: float) -> void:
	_aide.visible = oui
	# Dans la barre du haut ; sans barres, en bas (l'interface du jeu est en haut)
	_aide.rect_position.y = 0.0 if _barres else taille.y - hauteur_barre
	_aide.modulate.a = lerp(0.5, 1.0, avancee)


func _glisser(barre: ColorRect, y: float) -> void:
	_tween.interpolate_property(barre, "rect_position:y", barre.rect_position.y, y, duree_barres, Tween.TRANS_CUBIC, Tween.EASE_OUT)


func _creer_barre(y: float) -> ColorRect:
	var barre = ColorRect.new()
	barre.color = Color.black
	barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barre.rect_position = Vector2(0, y)
	barre.rect_size = Vector2(taille.x, hauteur_barre)
	add_child(barre)
	return barre


# Petite fabrique de textes, pour les étapes aussi
func creer_texte(parent: Node, police: Font, alignement: int) -> Label:
	var label = Label.new()
	label.add_font_override("font", police)
	label.align = alignement
	label.valign = Label.VALIGN_CENTER
	label.autowrap = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
