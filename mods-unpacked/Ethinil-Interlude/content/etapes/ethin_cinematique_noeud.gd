extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# =============================================================================
#  ÉTAPE « CINÉMATIQUE » : à l'écran. Chaque phrase apparaît, reste,
#  disparaît. Un appui court passe à la phrase suivante.
# =============================================================================

const POLICE = preload("res://resources/fonts/actual/base/font_40_outline.tres")
const FONDU = 0.4
const ETHIN_TEXTE = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")

var _phrase: Label
var _numero := -1
var _temps := 0.0


func _ready() -> void:
	var ecran = lecteur.ecran
	_phrase = ecran.creer_texte(cadre(), POLICE, Label.ALIGN_CENTER)
	_phrase.rect_position = Vector2(60, ecran.taille.y - ecran.hauteur_barre)
	_phrase.rect_size = Vector2(ecran.taille.x - 120, ecran.hauteur_barre)
	jouer_son(recette.sound)
	_phrase_suivante()


func _phrase_suivante() -> void:
	_numero += 1
	_temps = 0.0
	_phrase.modulate.a = 0.0
	if _numero >= recette.texts.size():
		set_process(false)
		terminer()
		return
	_phrase.text = ETHIN_TEXTE.preparer_texte(recette.texts[_numero])


func _process(delta: float) -> void:
	_temps += delta
	if _temps >= recette.seconds_per_text:
		_phrase_suivante()
		return
	# Le plus petit des deux fondus : celui du début, celui de la fin
	var reste = recette.seconds_per_text - _temps
	_phrase.modulate.a = clamp(min(_temps, reste) / FONDU, 0.0, 1.0)


func appui() -> void:
	# On saute au fondu de fin
	if is_processing():
		_temps = max(_temps, recette.seconds_per_text - FONDU)
