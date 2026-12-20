extends Reference

# =============================================================================
#  Le PRIX de la prochaine évolution, écrit sous le bouton « Évolution » de
#  la boutique (solo et coop) : le joueur sait ce que ça lui coûtera avant
#  même d'ouvrir la fenêtre.
#   - « Prix : 35 PV Max », puis « (20 fixes + 15 manquants) » s'il manque
#     des âmes (payées en PV Max) ; coupé sur 3 lignes si ça permet une
#     police plus grande et qu'il y a la place ;
#   - « Prix : 6 PV Max », puis « (20 fixes − 14 âmes en trop) » quand des
#     âmes en trop paient une partie ;
#   - « Prix : gratuit » (les âmes en trop paient tout) ;
#   - en rouge si on ne peut pas payer (ça tuerait).
#
#  PLACEMENT (pensé pour la coop) : le texte est rangé DANS la zone de la
#  hache, à côté de sa case, avec le bouton : [bouton] au-dessus,
#  [prix] en dessous, le tout centré sur la hauteur de la case de la hache.
#  Le bouton rapetisse pour laisser la place au texte : rien ne déborde sur
#  la zone des objets, même dans les colonnes étroites de la coop.
#  Fonctions « static » : outils sans objet (Unity : classe statique).
# =============================================================================

const COULEUR = Color(0.98, 0.91, 0.84)          # comme le mot du bouton
const COULEUR_ROUGE = Color(1.0, 0.122, 0.31)    # le rouge du Berserker
const POLICE = preload("res://resources/fonts/actual/base/font_26_outline.tres")


# « cadre » : la zone où se trouve le bouton (ScrollSizeContainer, un simple
# Control : ses enfants se placent librement)
static func creer(cadre: Control) -> Label:
	var l = Label.new()
	l.align = Label.ALIGN_CENTER
	l.valign = Label.VALIGN_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_font_override("font", POLICE)
	cadre.add_child(l)
	return l


static func maj(l: Label, e: Dictionary) -> void:
	if l == null:
		return
	l.visible = e.a_hache and not e.dernier
	if not l.visible:
		return
	var prix = TranslationServer.translate("ETHBK_EVOLUTION_FREE") if e.total <= 0 else "%d %s" % [e.total, TranslationServer.translate("STAT_MAX_HP")]
	var titre = TranslationServer.translate("ETHBK_EVOLUTION_COST_TITLE") + " " + prix
	# Le détail du calcul (le prix fixe du stade, plus les âmes manquantes
	# payées en PV Max, ou moins les âmes en trop)
	var calcul = ""
	if e.manque > 0:
		calcul = TranslationServer.translate("ETHBK_EVOLUTION_COST_DETAIL_MISSING").format([e.prix, e.manque])
	elif e.paye_ames > 0:
		calcul = TranslationServer.translate("ETHBK_EVOLUTION_COST_DETAIL_EXTRA").format([e.prix, e.paye_ames])
	# Gardés sur le Label : ranger() choisit ensuite 2 ou 3 lignes selon la
	# place (il peut être rappelé sans maj, quand la boutique se range)
	l.set_meta("ethbk_morceaux", [titre, calcul])
	l.text = titre if calcul == "" else titre + "\n" + calcul
	l.add_color_override("font_color", COULEUR_ROUGE if e.mortel else COULEUR)


const TAILLE_MIN = 14   # en dessous, le texte devient illisible


# La largeur VRAIMENT visible à droite de « gauche ». Le cadre (le contenu
# d'une zone qui défile) peut être plus large que ce qu'on voit : la zone
# qui défile (ScrollContainer), ou un parent qui coupe ce qui dépasse
# (Clip Content), cache le reste. On prend le bord droit le plus à gauche
# parmi ces parents. (Unity : un RectMask2D sur la ScrollView.)
static func largeur_visible(cadre: Control, gauche: float) -> float:
	var droite = cadre.get_global_rect().end.x
	var p = cadre.get_parent()
	while p != null:
		if p is Control and (p is ScrollContainer or p.rect_clip_content):
			droite = min(droite, p.get_global_rect().end.x)
		p = p.get_parent()
	# Un petit écart, pour ne pas coller au bord
	return droite - 6.0 - (cadre.rect_global_position.x + gauche)


# Une copie de la police à la bonne taille, posée sur le Label. Gardée tant
# que la taille ne change pas (pas de nouvelle copie à chaque mise à jour).
static func police_de_taille(l: Label, taille: int) -> Font:
	if l.has_meta("ethbk_taille") and l.get_meta("ethbk_taille") == taille:
		return l.get_font("font")
	var police = POLICE
	if taille != POLICE.size:
		police = POLICE.duplicate()
		police.size = taille
	l.add_font_override("font", police)
	l.set_meta("ethbk_taille", taille)
	return police


# Hauteur réservée au texte : une ligne de la police par ligne de texte
static func hauteur(l: Label = null) -> float:
	var lignes = 1 if l == null else l.text.split("\n").size()
	return POLICE.get_height() * lignes


# Largeur du texte : celle de sa ligne la plus longue
static func ligne_la_plus_large(l: Label) -> float:
	var w = 0.0
	for ligne in l.text.split("\n"):
		w = max(w, POLICE.get_string_size(ligne).x)
	return w


# Place le bouton et le prix l'un sous l'autre dans la zone libre à droite
# de la hache : x = gauche, largeur et hauteur max disponibles, centrés sur
# centre_y. Le bouton garde les proportions de son image.
# Part minimale de la hauteur laissée au bouton quand le texte prend des
# lignes en plus
const PART_MIN_BOUTON = 0.45


# Les mises en lignes possibles du texte : 2 lignes (titre / calcul), ou 3
# lignes (le calcul coupé avant son « + » ou son « − »)
static func versions(l: Label) -> Array:
	if not l.has_meta("ethbk_morceaux"):
		return [l.text]
	var m = l.get_meta("ethbk_morceaux")
	if m[1] == "":
		return [m[0]]
	var liste = [m[0] + "\n" + m[1]]
	for signe in [" + ", " − "]:
		var i = m[1].find(signe)
		if i > 0:
			liste.append(m[0] + "\n" + m[1].substr(0, i) + "\n" + m[1].substr(i + 1))
			break
	return liste


# Taille de police (en px) pour que ce texte tienne dans la largeur
static func taille_pour(texte: String, largeur_max: float) -> int:
	var w = 0.0
	for ligne in texte.split("\n"):
		w = max(w, POLICE.get_string_size(ligne).x)
	var echelle = min(1.0, largeur_max / max(1.0, w))
	return int(max(TAILLE_MIN, floor(POLICE.size * echelle)))


# Choisit la version qui permet la plus GRANDE police, si la hauteur le
# permet (le bouton garde au moins PART_MIN_BOUTON de la hauteur)
static func choisir_lignes(l: Label, largeur_max: float, hauteur_max: float) -> void:
	var meilleur = ""
	var meilleure_taille = -1
	for texte in versions(l):
		var taille = taille_pour(texte, largeur_max)
		var h = POLICE.get_height() * taille / float(POLICE.size) * texte.split("\n").size()
		var tient = hauteur_max - h >= hauteur_max * PART_MIN_BOUTON
		if meilleur == "" or (tient and taille > meilleure_taille):
			meilleur = texte
			meilleure_taille = taille
	l.text = meilleur


static func ranger(bouton: Control, l: Label, gauche: float, largeur_max: float, hauteur_max: float, centre_y: float, hauteur_cadre: float) -> void:
	if l != null and l.visible:
		choisir_lignes(l, largeur_max, hauteur_max)
	var taille = taille_pour(l.text, largeur_max) if (l != null and l.visible) else POLICE.size
	var h_texte = POLICE.get_height() * taille / float(POLICE.size) * l.text.split("\n").size() if (l != null and l.visible) else 0.0
	var tex = bouton.texture_normal
	var ratio = float(tex.get_height()) / tex.get_width()
	var h_bouton = min(largeur_max * ratio, hauteur_max - h_texte)
	h_bouton = max(h_bouton, 1.0)
	var largeur = h_bouton / ratio
	var total = h_bouton + h_texte
	var haut = clamp(centre_y - total / 2.0, 0.0, max(0.0, hauteur_cadre - total))
	bouton.rect_size = Vector2(largeur, h_bouton)
	bouton.rect_position = Vector2(gauche, haut)
	if l != null:
		# Le texte peut être plus large que le bouton (petites colonnes) : on
		# le centre sous le bouton.
		# Trop large pour la zone ? On ne RÉTRÉCIT PAS le texte dessiné (ça
		# le pixellise, comme une image réduite) : on le redessine avec une
		# police plus petite (DynamicFont = police vectorielle, nette à toute
		# taille). Unity : changer la taille de police d'un TextMeshPro
		# plutôt que le scale de son objet.
		var police = police_de_taille(l, taille)
		l.rect_scale = Vector2.ONE
		var w = 0.0
		for ligne in l.text.split("\n"):
			w = max(w, police.get_string_size(ligne).x)
		w = min(max(w, largeur), largeur_max)
		l.rect_size = Vector2(w, h_texte)
		var centre_x = gauche + largeur / 2.0
		var x = clamp(centre_x - w / 2.0, gauche, gauche + largeur_max - w)
		l.rect_position = Vector2(x, haut + h_bouton)
