extends NullEffect

# =============================================================================
#  Effet « Transformation » (bibliothèque Transformations)
#
#  À poser dans les Effects d'un personnage. Comme tous nos effets spéciaux,
#  c'est un NullEffect : le jeu ne fait rien avec, c'est notre moteur
#  (extensions/main.gd) qui le lit.
#
#  Deux façons de s'en servir :
#    - TELLE QUELLE : on crée un .tres avec ce script et on règle les cases
#      dans l'Inspecteur (le perso change d'apparence, joue sa cinématique…) ;
#    - EN HÉRITANT : un mod écrit son propre script qui commence par
#        extends "res://mods-unpacked/Ethinil-Transformations/content/ethtr_effet_transformation.gd"
#      et remplace transformer() / detransformer() pour faire ce qu'il veut
#      (la Magical Girl y inverse ses malus en bonus).
#
#  Unity : c'est l'équivalent d'un ScriptableObject dont on peut faire des
#  sous-classes.
# =============================================================================

# --- Identité ---------------------------------------------------------------

# Écrit sur le « post-it » posé sur la patate pendant la transformation
# (meta "ethinil_transformation"). Les armes et objets s'en servent pour
# savoir EN QUOI on est transformé (ex. le Sceptre : "magical_girl").
export(String) var transformation_name = ""

# Couleur du THÈME du personnage : celle du chrono pendant la forme et de
# la ligne de description de cet effet (« Text Key »).
# Alpha 0 = on garde les couleurs normales du jeu.
export(Color) var theme_color = Color(1, 1, 1, 0)
# Ce que « Theme Color » colore dans le texte de la fiche (« Text Key ») :
#  - WHOLE_TEXT : tout le texte (comme avant) ;
#  - TITLE_ONLY : seulement le titre, jusqu'au premier « : » compris
#    (« Rage : »), le reste en blanc : plus lisible pour un long texte ;
#  - NONE : rien, le texte s'affiche tel qu'il est écrit dans la traduction
#    (utile si le mod colore lui-même ses textes, ex. balises de Signature).
# « Theme Color » sert quand même au chrono et aux jauges.
enum TextColor { WHOLE_TEXT, TITLE_ONLY, NONE }
export(TextColor) var text_color = TextColor.WHOLE_TEXT

# Valeurs glissées dans le texte (« Text Key ») à la place de {0}, {1}…,
# dans l'ordre de la liste (ex. des durées : [ "8", "5" ]). Vide = texte
# sans valeurs.
export(Array, String) var text_args = []

# Couleur de chaque valeur, dans le même ordre, comme le jeu : Positive
# (vert), Negative (rouge), Neutral (couleur du texte). Liste plus courte =
# les valeurs suivantes restent neutres. Suit les couleurs des options du jeu.
export(Array, int, "Neutral", "Positive", "Negative") var text_arg_signs = []

# --- Quand ? ----------------------------------------------------------------

# Ce qui déclenche la transformation (un .tres de déclencheur, voir le
# dossier content/declencheurs/ : mi-vague, fin de vague…)
export(Resource) var trigger = null

# Ce qui ramène à la normale (même famille de .tres que le déclencheur)
export(Resource) var return_trigger = null

# Règle de fin de vague : si la transformation tombe dans les X dernières
# secondes (seconde 0 comprise), elle n'a pas lieu tout de suite.
# 0 = pas de marge (on se transforme même à la dernière seconde).
export(float) var end_of_wave_margin = 5.0
# … et ce qu'on en fait : cochée = reportée au début de la vague suivante
# (ex. Loup-garou : la pleine lune finit toujours par arriver) ;
# décochée = simplement annulée pour cette vague (ex. Magical Girl).
export(bool) var postpone_to_next_wave = true

# --- Comment ? --------------------------------------------------------------

# La cinématique (un .tres EthtrCinematique). Vide = transformation instantanée.
export(Resource) var cinematic = null

# Ce qui change pendant la forme : une liste d'effets de forme (.tres du
# dossier content/formes/ : stats, fusion d'armes…), appliqués dans l'ordre.
export(Array, Resource) var form_effects = []

# Changement de visage : chaque image de « face_human_form » trouvée sur la
# patate est remplacée par l'image au même rang dans « face_transformed »
# (au moment de la bascule de la cinématique), puis remise au retour.
export(Array, Texture) var face_human_form = []
export(Array, Texture) var face_transformed = []

# --- Paliers ----------------------------------------------------------------

# Transformation à PALIERS (ex. le Super Guerrier) : une liste de .tres
# « Palier » (content/ethtr_palier.gd). Si elle n'est pas vide, le moteur
# ignore « Trigger », « Return Trigger », « Form Effects » et
# « Face Transformed » : chaque palier a les siens. Le perso monte d'un palier
# à chaque fois que le Trigger du palier suivant se déclenche, et garde le
# palier atteint jusqu'à la fin de la partie (réappliqué sans cinématique au
# début de chaque vague).
export(Array, Resource) var tiers = []

# --- Indicateur -------------------------------------------------------------

# Petite image dans le HUD qui montre la progression (un .tres
# EthtrIndicateur, voir content/indicateur/). Vide = pas d'indicateur.
export(Resource) var indicator = null
# D'AUTRES indicateurs, autant qu'on veut, chacun avec son emplacement
# (case « Anchor » de chaque indicateur : à côté des PV, sous les PV, près
# du chrono, un bord d'écran, avec les caisses…). « Indicator » ci-dessus
# compte comme le premier. Deux indicateurs du même joueur au même
# emplacement se rangent l'un après l'autre (dans l'ordre de la liste).
# Un mod peut y mettre son propre indicateur (un script qui hérite de
# ethtr_indicateur.gd et remplace creer_noeud(), ex. la jauge d'âmes du
# Berserker, qui ne suit pas la transformation).
export(Array, Resource) var indicators = []

# --- Aura ---------------------------------------------------------------------

# Aura animée autour de la patate pendant que la jauge se remplit (un .tres
# EthtrAura, voir content/aura/). Vide = pas d'aura.
export(Resource) var aura = null

# --- Lévitation -------------------------------------------------------------

# Les matériaux autour s'élèvent puis sont récoltés pendant que la jauge se
# remplit (un .tres EthtrLevitation, voir content/levitation/). Vide = rien.
export(Resource) var levitation = null

# --- Son de charge ----------------------------------------------------------

# Un son en boucle qui monte en puissance avec la jauge pendant qu'elle se
# remplit (un .tres EthtrSonCharge, voir content/son/). Vide = rien.
export(Resource) var charge_sound = null


# Identifiant pour recréer l'effet en rechargeant une partie. Un script qui
# hérite de celui-ci DOIT donner le sien (sinon le jeu confondrait les deux).
static func get_id() -> String:
	return "ethtr_transformation"


# --- À remplacer dans un script qui hérite --------------------------------

# Appelé par le moteur au moment où la patate se transforme
func transformer(_player_index: int) -> void:
	pass


# Appelé par le moteur au retour à la normale (et en quittant la vague)
func detransformer(_player_index: int) -> void:
	pass


# --- Effets de forme (appelés par le moteur, ne pas remplacer) ------------

# Le perso reçoit l'effet (début de partie) : partie « permanente » des
# effets de forme (ce qui vaut quand il n'est pas transformé).
# (Un script qui remplace apply() sans rappeler celui-ci n'en a pas : c'est le
# cas de la Magical Girl, qui gère tout elle-même.)
func apply(player_index: int) -> void:
	for forme in form_effects:
		if forme != null:
			forme.permanent_appliquer(player_index)


func unapply(player_index: int) -> void:
	for forme in form_effects:
		if forme != null:
			forme.permanent_retirer(player_index)


func formes_appliquer(player_index: int, joueur) -> void:
	for forme in form_effects:
		if forme != null:
			forme.appliquer(player_index, joueur)


# Dans l'ordre inverse : le dernier appliqué est le premier retiré
func formes_retirer(player_index: int, joueur) -> void:
	for i in range(form_effects.size() - 1, -1, -1):
		if form_effects[i] != null:
			form_effects[i].retirer(player_index, joueur)


# --- Outils communs ---------------------------------------------------------

# Les images du visage au palier p (0 = forme normale = « Face Human Form »).
# Une case vide dans un palier = l'image du palier d'avant.
func visage_du_palier(p: int) -> Array:
	var images = face_human_form.duplicate()
	for n in range(1, p + 1):
		if n - 1 >= tiers.size() or tiers[n - 1] == null:
			continue
		var f = tiers[n - 1].face
		for r in images.size():
			if r < f.size() and f[r] != null:
				images[r] = f[r]
	return images


# Un objet qui change le visage du palier « depuis » au palier « vers »
func changement_de_palier(depuis: int, vers: int):
	var v = load("res://mods-unpacked/Ethinil-Transformations/content/ethtr_visage.gd").new()
	v.de = visage_du_palier(depuis)
	v.vers = visage_du_palier(vers)
	return v


# Change le visage. « sprites » = les calques de la patate : pour le joueur,
# player._item_appearances (un Sprite par calque d'apparence).
# transforme = true : human form -> transformed ; false : l'inverse.
func changer_visage(sprites: Array, transforme: bool) -> void:
	var de = face_human_form if transforme else face_transformed
	var vers = face_transformed if transforme else face_human_form
	for sprite in sprites:
		if not is_instance_valid(sprite) or not sprite is Sprite:
			continue
		var rang = de.find(sprite.texture)
		if rang >= 0 and rang < vers.size() and vers[rang] != null:
			sprite.texture = vers[rang]


# Texte de la fiche du perso : la clé de traduction « Text Key » de
# l'Inspecteur (vide = pas de ligne de texte).
func get_text(_player_index: int, _colored: bool = true) -> String:
	if text_key == "":
		return ""
	var texte = Text.text(text_key.to_upper(), text_args, ethtr_signes_args())
	if text_color == TextColor.NONE:
		return texte
	if text_color == TextColor.TITLE_ONLY:
		var fin = texte.find(":")
		if fin >= 0:
			return colorer(texte.substr(0, fin + 1), theme_color) + texte.substr(fin + 1)
	return colorer(texte, theme_color)


# Text Arg Signs (0, 1, 2) -> signes du jeu (Sign.NEUTRAL / POSITIVE / NEGATIVE)
func ethtr_signes_args() -> Array:
	if text_arg_signs.empty():
		return []
	var signes = []
	for i in text_args.size():
		var choix = text_arg_signs[i] if i < text_arg_signs.size() else 0
		match choix:
			1:
				signes.append(Sign.POSITIVE)
			2:
				signes.append(Sign.NEGATIVE)
			_:
				signes.append(Sign.NEUTRAL)
	return signes


# Entoure un texte d'une balise de couleur BBCode (si alpha > 0)
static func colorer(texte: String, color: Color) -> String:
	if color.a <= 0.0 or texte == "":
		return texte
	return "[color=#" + color.to_html(false) + "]" + texte + "[/color]"


func get_args(_player_index: int) -> Array:
	return []


func get_args_tool() -> Array:
	return []
