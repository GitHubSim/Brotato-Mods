extends "res://items/global/effect_line.gd"

# =============================================================================
#  Ligne de description (effet d'un perso, d'une arme, d'un objet).
#
#  On laisse le jeu afficher la ligne, puis on retouche le texte :
#    [c=nom]...[/c]       -> [color=#......]...[/color]   (couleur nommée)
#    [quote]...[/quote]   -> couleur « quote » + italique
#    [quote=nom]...[/quote] -> couleur « nom » + italique
#    [tr=CLE]             -> le texte traduit du jeu pour CLE
#                            (ex. [tr=STAT_MAX_HP] -> « PV Max »)
#    [br]                 -> retour à la ligne (sans nouveau point de liste)
#    [tremble]...[/tremble] -> texte qui tremble   ([shake] de Godot, réglé)
#    [ondule]...[/ondule]   -> texte qui ondule    ([wave] de Godot, réglé)
#    [tornade]...[/tornade] -> lettres qui tournent ([tornado] de Godot, réglé)
#  et, si le texte contient de l'italique, on donne au RichTextLabel une
#  police italique (le jeu n'en a pas : sans ça, [i] s'affiche droit).
#
#  Les couleurs viennent des palettes chargées par le mod_main.gd de
#  Brotato Tweak Suite (module Signature).
# =============================================================================

const ETHSIG_META_COLORS = "ethsig_colors"
const ETHSIG_ITALIC_DATA = "res://mods-unpacked/Ethinil-BrotatoTweakSuite/signature/fonts/Anybody-MediumItalic.ttf"
# Couleur d'une citation quand aucune n'est précisée
const ETHSIG_QUOTE_COLOR = "quote"
# Si un nom de couleur est inconnu (faute de frappe…) : blanc
const ETHSIG_UNKNOWN_COLOR = Color(1, 1, 1)
# Espace au-dessus d'une citation (le jeu met 5 au-dessus de chaque ligne)
const ETHSIG_QUOTE_MARGIN_TOP = 20

# Texte animé. Godot 3 sait déjà animer les lettres d'un RichTextLabel avec
# des balises intégrées : [shake], [wave], [tornado], [fade], [rainbow].
# Nos balises à nous sont juste ces effets avec de bons réglages, pour que
# tous les mods tremblent pareil. Les balises de Godot marchent aussi
# directement, avec leurs paramètres (ex. [shake rate=30 level=10]).
# Attention aux unités (lues dans le code source de Godot 3) :
#   shake   : level divisé par 10 -> level=10 = 1 px ; rate = changements/s
#   wave    : amp divisé par 10   -> amp=40 = 4 px ; freq = vitesse
#   tornado : radius en PIXELS, PAS divisé -> radius=5 = cercles de 5 px
#             (radius=50 : les lettres tournent sur 50 px, sortent du cadre
#             et sont coupées) ; freq = vitesse
const ETHSIG_TREMBLE = "[shake rate=15 level=5]"
const ETHSIG_ONDULE = "[wave amp=40 freq=4]"
const ETHSIG_TORNADE = "[tornado radius=2 freq=6]"

var ethsig_re_c: RegEx = null
var ethsig_re_quote: RegEx = null
var ethsig_re_tr: RegEx = null


func _display_effect(player_index: int, _effect: Effect, colored: bool = true, activate_tab: bool = true, removed_by_mutation: bool = false):
	._display_effect(player_index, _effect, colored, activate_tab, removed_by_mutation)
	ethsig_retoucher()


func _display_special_text(text: String, icon: Texture = null, locked_item: bool = false):
	._display_special_text(text, icon, locked_item)
	ethsig_retoucher()


func ethsig_retoucher() -> void:
	# Le jeu supprime la ligne si son texte est vide : rien à faire
	if is_queued_for_deletion() or text_descr == null:
		return
	var avant: String = text_descr.bbcode_text
	if avant.find("[") == -1:
		return
	var est_citation = avant.find("[quote") != -1
	var apres = ethsig_convertir(avant)
	# La police italique doit être en place AVANT de donner le texte : le
	# RichTextLabel choisit ses polices au moment où il lit les balises.
	if apres.find("[i]") != -1:
		ethsig_police_italique()
		text_descr.bbcode_text = apres
	elif apres != avant:
		text_descr.bbcode_text = apres
	if est_citation:
		ethsig_style_citation()


# Remplace nos balises par celles que Godot comprend
func ethsig_convertir(texte: String) -> String:
	if ethsig_re_c == null:
		ethsig_re_c = RegEx.new()
		ethsig_re_c.compile("\\[c=([A-Za-z0-9_]+)\\]")
		ethsig_re_quote = RegEx.new()
		ethsig_re_quote.compile("\\[quote(=([A-Za-z0-9_]+))?\\]")
		ethsig_re_tr = RegEx.new()
		ethsig_re_tr.compile("\\[tr=([A-Za-z0-9_]+)\\]")
	var couleurs: Dictionary = Engine.get_meta(ETHSIG_META_COLORS) if Engine.has_meta(ETHSIG_META_COLORS) else {}

	# [tr=CLE] -> traduction du jeu. En PREMIER : un nom de stat traduit
	# pourrait lui-même contenir des balises.
	# Pourquoi : écrire « PV Max » en dur dans nos textes, c'est risquer
	# qu'ils ne correspondent plus au jeu le jour où le dev renomme la stat
	# (et c'est déjà traduit dans toutes les langues du jeu).
	for m in ethsig_re_tr.search_all(texte):
		texte = texte.replace(m.get_string(0), tr(m.get_string(1)))

	# [br] -> retour à la ligne, DANS la même ligne de description (même
	# puce). On ne met pas « \n » dans le CSV : le jeu ne l'utilise jamais
	# dans ses traductions, alors qu'une balise à nous, on sait ce qu'elle fait.
	texte = texte.replace("[br]", "\n")

	# [tremble] / [ondule] -> effets animés de Godot
	texte = texte.replace("[tremble]", ETHSIG_TREMBLE).replace("[/tremble]", "[/shake]")
	texte = texte.replace("[ondule]", ETHSIG_ONDULE).replace("[/ondule]", "[/wave]")
	texte = texte.replace("[tornade]", ETHSIG_TORNADE).replace("[/tornade]", "[/tornado]")

	# [c=nom] -> [color=#......]
	for m in ethsig_re_c.search_all(texte):
		texte = texte.replace(m.get_string(0), "[color=#" + ethsig_couleur(couleurs, m.get_string(1)).to_html(false) + "]")
	texte = texte.replace("[/c]", "[/color]")

	# [quote] / [quote=nom] -> couleur + italique
	for m in ethsig_re_quote.search_all(texte):
		var nom = m.get_string(2) if m.get_string(2) != "" else ETHSIG_QUOTE_COLOR
		texte = texte.replace(m.get_string(0), "[color=#" + ethsig_couleur(couleurs, nom).to_html(false) + "][i]")
	texte = texte.replace("[/quote]", "[/i][/color]")
	return texte


func ethsig_couleur(couleurs: Dictionary, nom: String) -> Color:
	if couleurs.has(nom):
		return couleurs[nom]
	push_warning("Signature : couleur inconnue « %s »" % nom)
	return ETHSIG_UNKNOWN_COLOR


# Une citation se détache des effets : un peu d'espace au-dessus, pas de
# puce (l'icône d'effet) devant, et centrée ([center] de Godot autour de
# toute la ligne).
func ethsig_style_citation() -> void:
	add_constant_override("margin_top", ETHSIG_QUOTE_MARGIN_TOP)
	icon_visible = false
	effect_icon.hide()
	if not text_descr.bbcode_text.begins_with("[center]"):
		text_descr.bbcode_text = "[center]" + text_descr.bbcode_text + "[/center]"


# Police italique = copie de la police normale de la ligne (même taille,
# même contour, mêmes polices de secours pour le chinois, le japonais…),
# avec seulement le dessin des lettres remplacé.
func ethsig_police_italique() -> void:
	var normale = text_descr.get_font("normal_font")
	if not (normale is DynamicFont):
		return
	var donnees = load(ETHSIG_ITALIC_DATA)
	if donnees == null:
		return
	var italique: DynamicFont = normale.duplicate()
	italique.font_data = donnees
	text_descr.add_font_override("italics_font", italique)
