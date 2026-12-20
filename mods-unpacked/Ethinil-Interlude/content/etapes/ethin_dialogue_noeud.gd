extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# =============================================================================
#  ÉTAPE « DIALOGUE » : à l'écran. Le portrait est posé sur la barre du bas,
#  le texte s'écrit lettre par lettre dedans.
#  Le texte est un RichTextLabel : il accepte le BBCode de Godot, et les
#  balises [tremble] / [ondule] / [tornade] (voir content/ethin.gd).
#  Appui court : finit d'écrire la réplique, puis passe à la suivante.
# =============================================================================

const POLICE = preload("res://resources/fonts/actual/base/font_40_outline.tres")
const PORTRAIT = 200.0   # côté du portrait, en pixels
const MARGE = 60.0
const ETHIN_TEXTE = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")

var _portrait: TextureRect
var _nom: Label
var _texte: RichTextLabel
var _fleche: Polygon2D
var _tween: Tween
var _numero := -1
var _lettres := 0.0
var _temps := 0.0        # depuis la fin de l'écriture
var _dernier_nom = null


func _ready() -> void:
	var taille = lecteur.ecran.taille
	var haut = taille.y - lecteur.ecran.hauteur_barre
	# Sans barres noires, un fond pour que le texte reste lisible
	if not lecteur.ecran.barres_visibles():
		var fond = ColorRect.new()
		fond.color = Color(0, 0, 0, 0.75)
		fond.rect_position = Vector2(0, haut)
		fond.rect_size = Vector2(taille.x, lecteur.ecran.hauteur_barre)
		fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cadre().add_child(fond)

	_portrait = TextureRect.new()
	_portrait.expand = true
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.rect_size = Vector2(PORTRAIT, PORTRAIT)
	_portrait.rect_position.y = haut - PORTRAIT
	cadre().add_child(_portrait)

	_nom = lecteur.ecran.creer_texte(cadre(), POLICE, Label.ALIGN_LEFT)
	_nom.rect_position.y = haut - 64
	_nom.rect_size = Vector2(taille.x - 2 * MARGE - PORTRAIT - 20, 56)

	# RichTextLabel (et non Label) : pour le BBCode et le texte animé
	_texte = RichTextLabel.new()
	_texte.bbcode_enabled = true
	_texte.scroll_active = false
	_texte.add_font_override("normal_font", POLICE)
	_texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texte.rect_position = Vector2(MARGE, haut + 16)
	_texte.rect_size = Vector2(taille.x - 2 * MARGE - 60, lecteur.ecran.hauteur_barre - 16)
	cadre().add_child(_texte)

	# Petit triangle « à vous d'appuyer »
	_fleche = Polygon2D.new()
	_fleche.polygon = PoolVector2Array([Vector2(-14, -8), Vector2(14, -8), Vector2(0, 10)])
	_fleche.position = Vector2(taille.x - MARGE, taille.y - 40)
	cadre().add_child(_fleche)

	_tween = Tween.new()
	add_child(_tween)
	_replique_suivante()


func _replique_suivante() -> void:
	_numero += 1
	# Une case vide dans la liste : on l'ignore
	while _numero < recette.lines.size() and recette.lines[_numero] == null:
		_numero += 1
	if _numero >= recette.lines.size():
		set_process(false)
		terminer()
		return
	var replique = recette.lines[_numero]
	var a_droite = replique.side == replique.Side.RIGHT
	var taille = lecteur.ecran.taille

	_portrait.texture = replique.image()
	_portrait.flip_h = a_droite   # il regarde vers le centre
	var x = taille.x - MARGE - PORTRAIT if a_droite else MARGE
	_portrait.rect_position.x = x

	_nom.text = tr(replique.nom())
	_nom.modulate = replique.name_color
	_nom.align = Label.ALIGN_RIGHT if a_droite else Label.ALIGN_LEFT
	_nom.rect_position.x = MARGE if a_droite else MARGE + PORTRAIT + 20

	_texte.bbcode_text = ETHIN_TEXTE.preparer_texte(replique.text, true)
	_texte.visible_characters = 0
	_lettres = 0.0
	_temps = 0.0
	_fleche.hide()
	jouer_son(replique.sound)

	# Quelqu'un d'autre prend la parole : son portrait arrive par le côté
	if _nom.text != _dernier_nom:
		_dernier_nom = _nom.text
		var decalage = 80 if a_droite else -80
		_tween.remove_all()
		_tween.interpolate_property(_portrait, "rect_position:x", x + decalage, x, 0.25, Tween.TRANS_BACK, Tween.EASE_OUT)
		_tween.interpolate_property(_portrait, "modulate:a", 0.0, 1.0, 0.15)
		_tween.start()


func _ecrit_encore() -> bool:
	return _texte.visible_characters >= 0


func _tout_ecrire() -> void:
	_texte.visible_characters = -1   # -1 = toutes les lettres


func _process(delta: float) -> void:
	if _ecrit_encore():
		_lettres += recette.letters_per_second * delta
		_texte.visible_characters = int(_lettres)
		# get_total_character_count : les lettres visibles, sans les balises
		if recette.letters_per_second <= 0.0 or _lettres >= _texte.get_total_character_count():
			_tout_ecrire()
		return
	_temps += delta
	if recette.auto_seconds > 0.0:
		if _temps >= recette.auto_seconds:
			_replique_suivante()
	else:
		# Clignote : visible 0,5 s sur 0,8 s
		_fleche.visible = fmod(_temps, 0.8) < 0.5


func appui() -> void:
	if not is_processing():
		return
	if _ecrit_encore():
		_tout_ecrire()
	else:
		_replique_suivante()
