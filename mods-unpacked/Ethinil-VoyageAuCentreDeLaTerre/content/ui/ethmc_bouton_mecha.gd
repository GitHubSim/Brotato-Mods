extends Button

# =============================================================================
#  Le BOUTON « 8R0-DR1LL » de la boutique (à droite de l'arme).
#
#  Il montre une petite jauge vivante (le même shader que la fenêtre : épave
#  qui devient neuve) et le % de réparation. Un clic ouvre la fenêtre du
#  mecha (c'est la boutique qui s'en occupe : extensions/shop.gd).
#
#  Le % est relu à chaque image (_process) : quand on installe un objet, la
#  jauge monte toute seule, sans que la boutique ait à prévenir le bouton.
#  Lire un nombre à chaque image ne coûte presque rien.
# =============================================================================

const STADES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")
const SHADER_JAUGE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_jauge.shader")
const IMAGE_EPAVE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_jauge_epave.png")
const IMAGE_NEUF = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_jauge_neuf.png")
const POLICE = preload("res://resources/fonts/actual/base/font_26_outline.tres")

const VITESSE_JAUGE = 4.0
const HAUTEUR_TEXTE = 30.0

var player_index: int = 0
# false (solo) : le mecha en haut, « Inspecter » en bas.
# true (coop, bouton plus large que haut) : le mecha À GAUCHE, et à sa
# droite le % au-dessus de « Inspecter ». À régler AVANT add_child.
var cote_a_cote: = false

var _image: TextureRect = null
var _materiau: ShaderMaterial = null
var _texte: Label = null
var _pourcentage: Label = null
var _affichee: float = -1.0
var _stade_affiche: int = -1


func _ready() -> void:
	focus_mode = FOCUS_ALL

	# La petite jauge : remplit le bouton, sauf la bande du texte en bas.
	# Les « anchors » (0 à 1) collent les bords de l'image à ceux du bouton,
	# les « margins » (en pixels) décalent depuis ces bords. Unity : les
	# ancres et offsets d'un RectTransform.
	_image = TextureRect.new()
	_image.texture = IMAGE_EPAVE
	_image.expand = true
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.anchor_right = 1.0
	_image.anchor_bottom = 1.0
	_image.margin_left = 6
	_image.margin_top = 6
	_image.margin_right = -6
	_image.margin_bottom = -HAUTEUR_TEXTE
	# IGNORE : la souris « traverse » l'image et arrive au bouton
	_image.mouse_filter = MOUSE_FILTER_IGNORE
	_materiau = ShaderMaterial.new()
	_materiau.shader = SHADER_JAUGE
	_materiau.set_shader_param("texture_neuf", IMAGE_NEUF)
	_image.material = _materiau
	add_child(_image)

	# « 8R0-DR1LL  37 % » en bas
	_texte = Label.new()
	_texte.add_font_override("font", POLICE)
	_texte.align = Label.ALIGN_CENTER
	_texte.valign = Label.VALIGN_CENTER
	_texte.anchor_top = 1.0
	_texte.anchor_right = 1.0
	_texte.anchor_bottom = 1.0
	_texte.margin_top = -HAUTEUR_TEXTE - 2
	_texte.margin_bottom = -2
	_texte.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_texte)

	# Le % en petit, en haut à droite (le texte du bas dit « Inspecter » :
	# les joueurs doivent comprendre qu'on peut cliquer sur le mecha)
	_pourcentage = Label.new()
	_pourcentage.add_font_override("font", POLICE)
	_pourcentage.align = Label.ALIGN_RIGHT
	_pourcentage.anchor_right = 1.0
	_pourcentage.margin_right = -8
	_pourcentage.margin_top = 4
	_pourcentage.modulate.a = 0.8
	_pourcentage.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_pourcentage)

	if cote_a_cote:
		var _e = connect("resized", self, "_disposer_cote_a_cote")
		_disposer_cote_a_cote()


# Disposition « côte à côte » : recalculée à chaque changement de taille du
# bouton (la boutique coop le redimensionne quand la colonne change).
# Ancres à 0 partout : on place chaque élément en pixels, à la main.
func _disposer_cote_a_cote() -> void:
	var l = rect_size.x
	var h = rect_size.y
	if l <= 0 or h <= 0:
		return
	# Le mecha : un carré à gauche, de la hauteur du bouton
	var carre = min(h, l * 0.6)
	for n in [_image, _texte, _pourcentage]:
		n.anchor_left = 0
		n.anchor_top = 0
		n.anchor_right = 0
		n.anchor_bottom = 0
	_image.rect_position = Vector2(6, 6)
	_image.rect_size = Vector2(carre - 12, h - 12)
	# À droite : le % puis « Inspecter », l'un sous l'autre, centrés
	var x = carre
	var largeur = max(10.0, l - carre - 8)
	_pourcentage.align = Label.ALIGN_CENTER
	_pourcentage.rect_position = Vector2(x, h / 2.0 - HAUTEUR_TEXTE - 2)
	_pourcentage.rect_size = Vector2(largeur, HAUTEUR_TEXTE)
	_texte.rect_position = Vector2(x, h / 2.0 + 2)
	_texte.rect_size = Vector2(largeur, HAUTEUR_TEXTE)


func _process(delta: float) -> void:
	var vrai = float(STADES.reparation(player_index))
	if _affichee < 0.0:
		_affichee = vrai
	elif abs(_affichee - vrai) > 0.01:
		_affichee = lerp(_affichee, vrai, min(1.0, delta * VITESSE_JAUGE))
		if abs(_affichee - vrai) < 0.05:
			_affichee = vrai
	_materiau.set_shader_param("progression", _affichee / 100.0)
	# Un MK attend d'être assemblé : le bouton « respire » (il s'éclaircit
	# et revient, modulate > 1 = plus lumineux) et affiche « MK2 prêt ! »
	_pourcentage.text = "%d %%" % int(round(_affichee))
	var survole = is_hovered() or has_focus()
	if STADES.assemblage_pret(player_index):
		var pulsation = 0.5 + 0.5 * sin(OS.get_ticks_msec() * 0.006)
		modulate = Color.white.linear_interpolate(Color(1.5, 1.35, 0.7), pulsation)
		_texte.text = tr("ETHMC_MK_PRET").format(["MK%d" % (STADES.stade(player_index) + 1)])
		_texte.add_color_override("font_color", Color(1, 0.8, 0.15))
	else:
		# Survol / sélection : le bouton s'éclaire (modulate > 1)
		modulate = Color(1.25, 1.25, 1.25) if survole else Color.white
		_texte.text = tr("ETHMC_INSPECTER")
		_texte.add_color_override("font_color", Color(1, 0.8, 0.15) if survole else Color.white)
	# Survol : le mecha grossit un peu (depuis son centre)
	_image.rect_pivot_offset = _image.rect_size / 2.0
	var echelle = 1.06 if survole else 1.0
	_image.rect_scale = _image.rect_scale.linear_interpolate(Vector2(echelle, echelle), min(1.0, delta * 12.0))
	var stade = STADES.stade(player_index)
	if stade != _stade_affiche:
		_stade_affiche = stade
		_colorer(stade)


# Le fond prend la couleur de rang de l'arme du stade, comme les cases de
# l'inventaire : MK2 bleu, MK3 violet, MK4 rouge (pilote et MK1 : normal).
# ItemService.get_color_from_tier(rang, true) = la version foncée de la
# couleur, celle que le jeu met en fond des cases.
func _colorer(stade: int) -> void:
	var noms = ["normal", "hover", "focus", "pressed"]
	if stade < 2:
		for nom in noms:
			add_stylebox_override(nom, null)
		return
	var rang = stade - 1   # MK2 -> 1 (bleu), MK3 -> 2 (violet), MK4 -> 3 (rouge)
	var fond = ItemService.get_color_from_tier(rang, true)
	var bord = ItemService.get_color_from_tier(rang)
	for nom in noms:
		var style = StyleBoxFlat.new()
		style.bg_color = fond if nom == "normal" else fond.lightened(0.15)
		style.border_color = bord if nom != "normal" else bord.darkened(0.3)
		style.set_border_width_all(3 if nom != "normal" else 2)
		style.set_corner_radius_all(8)
		add_stylebox_override(nom, style)
