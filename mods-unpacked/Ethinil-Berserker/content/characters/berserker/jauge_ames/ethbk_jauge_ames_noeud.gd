extends "res://mods-unpacked/Ethinil-Transformations/content/indicateur/ethtr_indicateur_noeud.gd"

# =============================================================================
#  Le nœud qui dessine la jauge d'âmes (réglages : ethbk_indicateur_ames.gd).
#
#  Il HÉRITE du nœud de base de Transformations : placement à l'écran
#  (_placer), masquage hors vague, rangement avec les autres indicateurs.
#  Il remplace seulement afficher(p) : au lieu de la progression de la
#  transformation (p), il montre les âmes de la hache.
#
#  La jauge : un TextureProgress à 3 couches (comme une barre de vie) :
#   - « under »    : la jauge vide (dessous)
#   - « progress » : la lave, dévoilée de gauche à droite selon la valeur
#   - « over »     : le cadre, la hache-crâne (dessus)
#  La lave ne commence pas au bord gauche de l'image (la hache est là) : on
#  convertit la part remplie (0 à 1) en part de l'image, entre lava_start
#  et lava_end.
#  Unity : une Image « Filled » horizontale, avec un fond et un cadre.
#
#  Sur la lave : le compte « âmes / seuil » (ex. « 37 / 50 »), puis
#  « REPUE » quand le seuil du stade suivant est atteint. Dans le rond à
#  droite : ce que la hache prendra à la fin de la vague (la morsure). Au dernier stade
#  (hache apaisée), la jauge disparaît (est_masque).
# =============================================================================

const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")

# (noms en « _ames_… » : le parent a déjà un « _jauge », et Godot 3
# refuse qu'un script enfant redéclare une variable du parent)
var _ames_lave: TextureProgress
var _ames_mot: Label
var _ames_dette: Label
var _ames_derniere_dette = -1   # pour repérer un nouveau coup mortel

# Le pulse du chiffre quand la dette grossit (coup mortel absorbé) : il
# grossit d'un coup, puis revient à sa taille avec un petit rebond
const PULSE_TAILLE = 1.8
const PULSE_DUREE = 0.4


# Godot 3 : le _ready du parent est appelé d'abord (il crée _pivot), puis
# le nôtre, sans « . »
func _ready() -> void:
	var r = _reglages
	_ames_lave = TextureProgress.new()
	_ames_lave.mouse_filter = MOUSE_FILTER_IGNORE
	_ames_lave.texture_under = r.empty_image
	_ames_lave.texture_progress = r.lava_image
	_ames_lave.texture_over = r.frame_image
	_ames_lave.fill_mode = TextureProgress.FILL_LEFT_TO_RIGHT
	_ames_lave.min_value = 0.0
	_ames_lave.max_value = 1.0
	_ames_lave.step = 0.0
	# L'image garde sa vraie taille : on met le nœud à l'échelle de « Size »
	if r.frame_image != null:
		_ames_lave.rect_scale = r.size / r.frame_image.get_size()
	_pivot.add_child(_ames_lave)

	_ames_mot = Label.new()
	_ames_mot.mouse_filter = MOUSE_FILTER_IGNORE
	_ames_mot.align = Label.ALIGN_CENTER
	_ames_mot.valign = Label.VALIGN_CENTER
	if r.word_font != null:
		_ames_mot.add_font_override("font", r.word_font)
	_ames_mot.add_color_override("font_color", r.word_color)
	var zone: Rect2 = r.word_area
	_ames_mot.rect_position = zone.position * r.size
	_ames_mot.rect_size = zone.size * r.size
	_pivot.add_child(_ames_mot)

	# Le chiffre dans le rond : ce que la hache prendra à la fin de la vague
	_ames_dette = Label.new()
	_ames_dette.mouse_filter = MOUSE_FILTER_IGNORE
	_ames_dette.align = Label.ALIGN_CENTER
	_ames_dette.valign = Label.VALIGN_CENTER
	if r.debt_font != null:
		_ames_dette.add_font_override("font", r.debt_font)
	_ames_dette.add_color_override("font_color", r.debt_color)
	_ames_dette.rect_position = r.debt_area.position * r.size
	_ames_dette.rect_size = r.debt_area.size * r.size
	_pivot.add_child(_ames_dette)


# Hache-démon apaisée (stade 5) : la jauge a rempli son rôle, elle
# disparaît (et la rage remonte à sa place, voir ethtr_indicateur_noeud.gd)
func est_masque() -> bool:
	# Lot B : cachée aussi sans hache-démon (elle ne suit que la hache)
	var e = ETHBK_EVOLUTION.etat(_player_index)
	return e.dernier or not e.a_hache


func afficher(_p: float) -> void:
	# Le parent teinte et fait pulser selon la transformation : pas nous
	modulate = Color(1, 1, 1, 1)
	_pivot.rect_scale = Vector2.ONE
	var r = _reglages
	var e = ETHBK_EVOLUTION.etat(_player_index)
	var part = 0.0
	var mot = ""
	if e.dernier:
		part = 1.0
		mot = tr("ETHBK_INSATIABLE")
	elif e.a_hache:
		part = ETHBK_EVOLUTION.part_vers_seuil(_player_index)
		if e.pret:
			mot = tr("ETHBK_SATED")
		else:
			mot = str(e.ames) + " / " + str(e.seuil)
	_ames_lave.value = lerp(r.lava_start, r.lava_end, part) if part > 0.0 else 0.0
	if _ames_mot.text != mot:
		_ames_mot.text = mot
	# Le rond : la morsure de fin de vague, calculée EXACTEMENT comme dans
	# extensions/main.gd : la même fonction (prix_morsure : vague × 1,stade,
	# arrondi au-dessus) + la dette des coups mortels. Une seule formule,
	# appelée aux deux endroits : ils ne peuvent plus se contredire.
	var dette = ""
	if e.a_hache and not e.dernier:
		var stade = ETHBK_EVOLUTION.stade(ETHBK_EVOLUTION.hache(_player_index))
		dette = str(ETHBK_EVOLUTION.prix_morsure(RunData.current_wave, stade) + ETHBK_EVOLUTION.dette(_player_index))
	if _ames_dette.text != dette:
		_ames_dette.text = dette
	# Un coup mortel vient d'être absorbé : la dette a grossi -> pulse
	# (on compare la DETTE seule : le numéro de vague qui change en début de
	# vague ne doit pas faire pulser)
	var d = ETHBK_EVOLUTION.dette(_player_index)
	if _ames_derniere_dette >= 0 and d > _ames_derniere_dette:
		ethbk_pulse_dette()
	_ames_derniere_dette = d


# Tween : une animation calculée par Godot entre deux valeurs (Unity : un
# DOTween / une coroutine qui fait varier la taille). On grossit autour du
# CENTRE du chiffre (rect_pivot_offset), pas de son coin en haut à gauche.
func ethbk_pulse_dette() -> void:
	_ames_dette.rect_pivot_offset = _ames_dette.rect_size / 2.0
	_ames_dette.rect_scale = Vector2.ONE * PULSE_TAILLE
	var tw = create_tween()
	tw.tween_property(_ames_dette, "rect_scale", Vector2.ONE, PULSE_DUREE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
