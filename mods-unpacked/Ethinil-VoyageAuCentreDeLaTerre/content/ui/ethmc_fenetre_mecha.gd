extends Control

# =============================================================================
#  FENÊTRE DU MECHA (lot 4.1) : où en est la réparation de 8R0-DR1LL.
#  S'ouvre en boutique avec le bouton « 8R0-DR1LL » (extensions/shop.gd).
#
#  De haut en bas :
#   - le MÉDAILLON du stade actuel (pilote, MK1… MK4), le % de réparation,
#     la BARRE segmentée (ethmc_barre.gd) et le prochain stade ;
#   - le SCHÉMA : le mecha au centre avec la jauge de réparation (le shader
#     testé dans test_jauge.tscn : épave en haut, mecha neuf en bas, ligne
#     jaune qui ondule et étincelles), et les 6 ANNEAUX des pièces
#     (ethmc_anneau.gd) reliés à leur pièce par des traits (ethmc_traits.gd) ;
#   - une ligne de règles, le bouton JOKER et « Fermer ».
#  JOKER (lot 4.2) : on choisit une pièce (survol / clic / manette sur son
#  anneau), puis le bouton Joker lui donne +1 point contre des pièces mécas
#  (2 la 1re fois, puis +1 à chaque fois : ethmc_pieces.gd).
#  Survoler un anneau (ou le sélectionner à la manette) affiche sa FICHE :
#  nom de la pièce, points, et la liste des objets installés dedans.
#
#  La partie fixe est dans ethmc_fenetre_mecha.tscn (modifiable dans
#  l'Inspecteur : polices, couleurs, tailles). Le schéma est construit ici,
#  en code, parce qu'il dépend des données (6 anneaux, positions calculées).
#
#  COOP : la fenêtre s'ouvre DANS LA COLONNE du joueur (extensions/
#  coop_shop.gd), et se réduit (rect_scale) pour y tenir. Chaque joueur
#  peut avoir la sienne ouverte en même temps : tout ce qu'elle lit est
#  rangé par joueur (player_index), et elle n'écoute que SA manette.
#
#  Ce qui est montré vient de ethmc_pieces.gd (points par pièce, objets
#  installés) et de ethmc_stades.gd (% de réparation, stade). La fenêtre
#  ne MODIFIE rien : elle lit, puis affiche.
# =============================================================================

signal fermee(player_index)
# Le joueur a cliqué « Assembler le MK2 » : la boutique ferme la fenêtre et
# lance la cinématique (content/cinematique/ethmc_cinematique.gd)
signal assembler_demande(player_index)

const PIECES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")
const STADES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")
const ANNEAU = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_anneau.gd")
const TRAITS = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_traits.gd")
const SHADER_JAUGE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_jauge.shader")
const IMAGE_EPAVE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_jauge_epave.png")
const IMAGE_NEUF = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/ui/ethmc_jauge_neuf.png")
const POLICE_FICHE = preload("res://resources/fonts/actual/base/font_26_outline.tres")

# Image du médaillon pour chaque stade (0 = pilote à pied)
const MEDAILLONS = [
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_icon.png",
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/stades/ethmc_mk1.png",
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/stades/ethmc_mk2.png",
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/stades/ethmc_mk3.png",
	"res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/stades/ethmc_mk4.png",
]

const JAUNE = Color(1, 0.8, 0.15)

# --- Mise en page du schéma (en pixels, dans le nœud « Schema ») ----------
# Le dessin du mecha, carré, au centre
const CADRE_MECHA = Rect2(180, 10, 460, 460)
# Centres des anneaux : 3 à gauche, 3 à droite
const X_GAUCHE = 70.0
const X_DROITE = 750.0
const Y_ANNEAUX = [90.0, 240.0, 390.0]
# Quelle pièce dans quel emplacement (index de PIECES.PIECES :
# 0 blindage, 1 cockpit, 2 canon, 3 jambes, 4 bras, 5 réacteur)
const PIECES_GAUCHE = [5, 0, 3]   # réacteur, blindage, jambes
const PIECES_DROITE = [2, 1, 4]   # canon, cockpit, bras
# Où est chaque pièce sur le dessin du mecha neuf, en fraction de l'image
# (0,0 = coin haut gauche ; 1,1 = coin bas droit). Repéré sur mk4.png.
const POINTS_PIECES = [
	Vector2(0.50, 0.57),   # 0 blindage : la plaque rayée du ventre
	Vector2(0.55, 0.36),   # 1 cockpit : la vitre
	Vector2(0.80, 0.13),   # 2 canon : en haut à droite
	Vector2(0.40, 0.84),   # 3 jambes : les pieds
	Vector2(0.76, 0.61),   # 4 bras : le poing droit
	Vector2(0.17, 0.40),   # 5 réacteur : le sac à dos aux grilles jaunes
]

# Vitesse à laquelle la jauge rattrape le vrai % (comme dans test_jauge)
const VITESSE_JAUGE = 4.0

var player_index: int = 0

var _mecha: TextureRect = null
var _materiau: ShaderMaterial = null
var _etincelles: CPUParticles2D = null
var _traits = null
var _anneaux: Array = []
var _affichee: float = 0.0     # % affiché (court après le vrai %)
var _anneau_fiche = null       # l'anneau dont la fiche est ouverte
var _piece_choisie: int = -1   # pièce visée par le Joker (-1 = aucune)
var a_change: bool = false     # vrai si un joker a été utilisé (la boutique se rafraîchit)
var en_colonne: bool = false   # coop : dans la colonne du joueur (réduite)

const SON_JOKER = preload("res://items/consumables/meca_parts/mechanize_weapon.wav")

onready var _medaillon_image: TextureRect = $"%MedaillonImage"
onready var _medaillon_texte: Label = $"%MedaillonTexte"
onready var _pourcentage: Label = $"%Pourcentage"
onready var _barre = $"%Barre"
onready var _prochain: RichTextLabel = $"%Prochain"

# Les ICÔNES à la place des mots : _prochain est un RichTextLabel (un Label
# qui comprend le BBCode, comme un mini HTML). Dans les traductions, on
# écrit [ING] et [MECA] ; _avec_icones les remplace par l'image du jeu.
const ICONE_INGENIERIE = "res://items/stats/engineering.png"
const ICONE_PIECE_MECA = "res://items/materials/meca_part_ui.png"
# Godot 3 pose le BAS d'une image sur la ligne de base du texte (on ne peut
# pas la centrer) : une icône à peu près de la hauteur des chiffres paraît
# centrée, une plus grande dépasse vers le haut.
const TAILLE_ICONE = 20


# Un nombre en vert si la condition est remplie, en rouge sinon (BBCode).
# On ne colore que le nombre : les icônes gardent leurs couleurs.
const VERT_OK = "#5ae65a"
const ROUGE_MANQUE = "#ff5a5a"


func _colorer(texte: String, ok: bool) -> String:
	return "[color=%s]%s[/color]" % [VERT_OK if ok else ROUGE_MANQUE, texte]


func _avec_icones(texte: String) -> String:
	var img = "[img=%dx%d]%s[/img]"
	texte = texte.replace("[ING]", img % [TAILLE_ICONE, TAILLE_ICONE, ICONE_INGENIERIE])
	return texte.replace("[MECA]", img % [TAILLE_ICONE, TAILLE_ICONE, ICONE_PIECE_MECA])
onready var _schema: Control = $"%Schema"
onready var _fermer: Button = $"%Fermer"
onready var _joker: Button = $"%Joker"
onready var _assembler: Button = $"%Assembler"
onready var _infobulle: PanelContainer = $"%Infobulle"
onready var _regle: RichTextLabel = $"%Regle"
onready var _info_colonne: VBoxContainer = $"%InfoColonne"


func _ready() -> void:
	var _e = _fermer.connect("pressed", self, "_on_fermer")
	_e = _joker.connect("pressed", self, "_on_joker")
	_e = _assembler.connect("pressed", self, "_on_assembler")
	# Le contenu du bouton : « Rafistoler [icône pièce]  2 [icône pièce méca] »
	_creer_contenu_joker()
	_construire_schema()
	_enfermer_focus()


# ---------------------------------------------------------------------------
#  Construction du schéma (une seule fois)
# ---------------------------------------------------------------------------
func _construire_schema() -> void:
	# 1) Le mecha avec la jauge. L'ÉPAVE est la texture du TextureRect,
	#    le NEUF est donné au shader (« texture_neuf »). Chaque fenêtre a
	#    son propre ShaderMaterial (new()), pour ne pas partager la valeur
	#    « progression » avec le petit bouton de la boutique.
	_mecha = TextureRect.new()
	_mecha.texture = IMAGE_EPAVE
	_mecha.expand = true
	_mecha.stretch_mode = TextureRect.STRETCH_SCALE
	_mecha.rect_position = CADRE_MECHA.position
	_mecha.rect_size = CADRE_MECHA.size
	_mecha.mouse_filter = MOUSE_FILTER_IGNORE
	_materiau = ShaderMaterial.new()
	_materiau.shader = SHADER_JAUGE
	_materiau.set_shader_param("texture_neuf", IMAGE_NEUF)
	_mecha.material = _materiau
	_schema.add_child(_mecha)

	# Les étincelles sur la ligne (mêmes réglages que dans test_jauge.tscn)
	_etincelles = CPUParticles2D.new()
	_etincelles.emitting = false
	_etincelles.amount = 40
	_etincelles.lifetime = 0.6
	_etincelles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_etincelles.emission_rect_extents = Vector2(CADRE_MECHA.size.x * 0.33, 3)
	_etincelles.direction = Vector2(0, -1)
	_etincelles.spread = 70.0
	_etincelles.gravity = Vector2(0, 400)
	_etincelles.initial_velocity = 140.0
	_etincelles.initial_velocity_random = 0.5
	_etincelles.scale_amount = 3.0
	_etincelles.scale_amount_random = 0.5
	var degrade = Gradient.new()
	degrade.colors = PoolColorArray([Color(1, 0.95, 0.6, 1), Color(1, 0.7, 0.1, 0)])
	_etincelles.color_ramp = degrade
	_mecha.add_child(_etincelles)

	# 2) Les traits (sous les anneaux, sur le mecha)
	_traits = TRAITS.new()
	_traits.rect_size = _schema.rect_min_size
	_schema.add_child(_traits)

	# 3) Les 6 anneaux
	_anneaux = []
	for i in PIECES.PIECES.size():
		_anneaux.append(null)
	for rangee in Y_ANNEAUX.size():
		_creer_anneau(PIECES_GAUCHE[rangee], Vector2(X_GAUCHE, Y_ANNEAUX[rangee]))
		_creer_anneau(PIECES_DROITE[rangee], Vector2(X_DROITE, Y_ANNEAUX[rangee]))


func _creer_anneau(piece: int, centre: Vector2) -> void:
	var anneau = ANNEAU.new()
	_schema.add_child(anneau)
	# rect_position = coin haut gauche : on décale pour que le CENTRE de
	# l'anneau tombe sur « centre »
	anneau.rect_position = centre - anneau.centre()
	# Les signaux du jeu, avec l'anneau en paramètre en plus ([anneau])
	var _e = anneau.connect("mouse_entered", self, "_montrer_fiche", [anneau])
	_e = anneau.connect("focus_entered", self, "_montrer_fiche", [anneau])
	_e = anneau.connect("mouse_exited", self, "_cacher_fiche", [anneau])
	_e = anneau.connect("focus_exited", self, "_cacher_fiche", [anneau])
	# Clic ou A sur l'anneau : il devient la pièce visée par « Rafistoler ».
	# (Pas au simple survol / passage : à la manette, pour descendre jusqu'au
	# bouton, on traverse d'autres anneaux, ils ne doivent pas voler le choix.)
	_e = anneau.connect("presse", self, "_on_anneau_presse")
	_anneaux[piece] = anneau


# ---------------------------------------------------------------------------
#  FOCUS : il ne doit jamais sortir de la fenêtre.
#
#  Le « focus », c'est le contrôle sélectionné : celui qui reçoit le clavier
#  et la manette (flèches, A). Par défaut, Godot choisit le voisin le plus
#  proche dans la direction demandée, PARMI TOUS les contrôles de l'écran :
#  depuis un anneau, une flèche pouvait donc sauter sur la boutique cachée
#  derrière la fenêtre.
#  On donne à chaque contrôle ses voisins EXPLICITES (focus_neighbour_*),
#  tous dans la fenêtre. « Soi-même » comme voisin = on reste sur place.
#
#        L0 ── R0        (L = anneaux de gauche, R = de droite)
#        L1 ── R1
#        L2 ── R2
#     Joker ── Fermer
# ---------------------------------------------------------------------------
func _enfermer_focus() -> void:
	var gauche = []
	var droite = []
	for i in Y_ANNEAUX.size():
		gauche.append(_anneaux[PIECES_GAUCHE[i]])
		droite.append(_anneaux[PIECES_DROITE[i]])
	var n = Y_ANNEAUX.size()
	for i in n:
		for cote in [[gauche, droite], [droite, gauche]]:
			var colonne = cote[0]
			var a: Control = colonne[i]
			var en_face: Control = cote[1][i]
			a.focus_neighbour_top = (colonne[i - 1] if i > 0 else a).get_path()
			# (sans « Rafistoler », mecha fini : on descend sur « Fermer »)
			var bas_colonne = _joker if (colonne == gauche and _joker.visible) else _fermer
			a.focus_neighbour_bottom = (colonne[i + 1] if i < n - 1 else bas_colonne).get_path()
			# Vers l'extérieur : on reste ; vers l'intérieur : l'anneau d'en face
			if colonne == gauche:
				a.focus_neighbour_left = a.get_path()
				a.focus_neighbour_right = en_face.get_path()
			else:
				a.focus_neighbour_left = en_face.get_path()
				a.focus_neighbour_right = a.get_path()
	_joker.focus_neighbour_top = gauche[n - 1].get_path()
	_joker.focus_neighbour_left = _joker.get_path()
	_joker.focus_neighbour_right = _fermer.get_path()
	_joker.focus_neighbour_bottom = _joker.get_path()
	_fermer.focus_neighbour_top = droite[n - 1].get_path()
	_fermer.focus_neighbour_left = (_joker if _joker.visible else _fermer).get_path()
	_fermer.focus_neighbour_right = _fermer.get_path()
	_fermer.focus_neighbour_bottom = _fermer.get_path()
	# Tab / Maj+Tab : on tourne en boucle dans la fenêtre
	var ordre = []
	for i in n:
		ordre.append(gauche[i])
		ordre.append(droite[i])
	if _joker.visible:
		ordre.append(_joker)
	ordre.append(_fermer)
	for i in ordre.size():
		ordre[i].focus_next = ordre[(i + 1) % ordre.size()].get_path()
		ordre[i].focus_previous = ordre[i - 1].get_path()
	# Souris : survoler un anneau le SÉLECTIONNE aussi. Souris et manette
	# parlent ainsi du même anneau, et sa fiche reste ouverte tant qu'on
	# n'en survole pas un autre (plus besoin de rester pile dessus).
	for a in ordre:
		# (cette fonction peut être rappelée : on ne connecte qu'une fois)
		if a != _fermer and a != _joker and not a.is_connected("mouse_entered", a, "grab_focus"):
			var _e = a.connect("mouse_entered", a, "grab_focus")
	# (les anneaux du haut montent vers « Assembler » s'il est là)
	_maj_focus_assembler()


# ---------------------------------------------------------------------------
#  Remplissage (à l'ouverture)
# ---------------------------------------------------------------------------
func ouvrir(p_player_index: int, p_en_colonne: bool = false) -> void:
	player_index = p_player_index
	en_colonne = p_en_colonne
	if en_colonne:
		# La colonne peut changer de taille (mise en page) : on recalcule
		var _e = connect("resized", self, "_ajuster_taille")
		# Le cadre grandit si son contenu change (bouton « Assembler »…)
		_e = $"%Cadre".connect("resized", self, "_ajuster_taille")
		call_deferred("_ajuster_taille")
	# Une pièce est visée d'office par « Rafistoler » : la moins avancée
	# (le bouton est utilisable tout de suite, sans devoir d'abord choisir)
	_choisir_piece(_piece_la_moins_avancee())
	_rafraichir()
	# La jauge part du % actuel (pas de montée à l'ouverture)
	_affichee = float(STADES.reparation(player_index))
	_appliquer_jauge()
	show()
	# Manette : on commence sur « Assembler » s'il est là, sinon « Fermer »
	# (B / Échap ferment aussi)
	Utils.focus_player_control(_assembler if _assembler.visible else _fermer, player_index)


# COOP : la fenêtre est dessinée pour le plein écran (schéma de 820 px).
# Dans une colonne plus étroite, on RÉDUIT le cadre (rect_scale, comme le
# « Scale » d'un RectTransform Unity) autour de son centre. Le
# CenterContainer le place d'après sa taille NON réduite : en réduisant
# depuis son centre (pivot), il reste centré. La souris suit la réduction.
const MARGE_COLONNE = 12.0

func _ajuster_taille() -> void:
	if not en_colonne:
		return
	var cadre: Control = $"%Cadre"
	var taille = cadre.get_combined_minimum_size()
	if taille.x <= 0 or taille.y <= 0:
		return
	var dispo = rect_size - Vector2(MARGE_COLONNE, MARGE_COLONNE) * 2.0
	var k = min(1.0, min(dispo.x / taille.x, dispo.y / taille.y))
	cadre.rect_pivot_offset = cadre.rect_size / 2.0
	cadre.rect_scale = Vector2(k, k)


# Remet à jour tout ce qui est affiché (à l'ouverture, et après un joker)
func _rafraichir() -> void:
	var pourcentage = STADES.reparation(player_index)
	var stade = STADES.stade(player_index)

	# Le médaillon du stade actuel
	_medaillon_image.texture = load(MEDAILLONS[stade])
	_medaillon_texte.text = tr("ETHMC_STADE_PILOTE") if stade == 0 else "MK%d" % stade

	# Le % et le prochain stade
	_pourcentage.text = tr("ETHMC_FENETRE_REPARATION").format([pourcentage])
	var suivant = "MK%d" % (stade + 1)
	_assembler.visible = STADES.assemblage_pret(player_index)
	if _assembler.visible:
		_assembler.text = tr("ETHMC_ASSEMBLER").format([suivant])
	if stade < STADES.SEUILS.size():
		# Les conditions du prochain MK sont TOUJOURS affichées, chaque
		# nombre en vert (on l'a) ou en rouge (pas encore) :
		#   ligne 1 : le % et l'Ingénierie
		#   ligne 2 : le coût en pièces mécas et combien on en a, pour
		#             qu'on pense à les garder au lieu de tout Rafistoler
		_prochain.bbcode_text = _avec_icones(tr("ETHMC_FENETRE_PROCHAIN").format([suivant,
			_colorer("%d %%" % STADES.SEUILS[stade], STADES.stade_suivant_atteint(player_index)),
			_colorer(str(STADES.INGENIERIE_REQUISE[stade + 1]), STADES.ingenierie_ok(player_index)),
			_colorer(str(STADES.pieces_mecas_requises(player_index)), STADES.pieces_mecas_ok(player_index))]))
	else:
		_prochain.bbcode_text = _avec_icones(tr("ETHMC_FENETRE_COMPLET"))
	_maj_focus_assembler()

	# Les anneaux et les traits
	var traits = []
	for piece in _anneaux.size():
		var anneau = _anneaux[piece]
		var points = PIECES.nombre(player_index, piece)
		anneau.regler(piece, points, PIECES.POINTS_PAR_PIECE, PIECES.icone(piece))
		var arrivee = CADRE_MECHA.position + POINTS_PIECES[piece] * CADRE_MECHA.size
		var centre = anneau.rect_position + anneau.centre()
		# Le trait part du BORD de l'anneau, pas de son centre
		var depart = centre + (arrivee - centre).normalized() * (ANNEAU.RAYON + 4)
		var couleur = ANNEAU.COULEUR_VIDE
		if points >= PIECES.POINTS_PAR_PIECE:
			couleur = ANNEAU.COULEUR_FINI
		elif points > 0:
			couleur = ANNEAU.COULEUR_REPARE
		traits.append([depart, arrivee, couleur])
	_traits.traits = traits
	_traits.update()
	_maj_joker()


# Le contenu du bouton « Rafistoler » : une rangée (HBoxContainer) posée
# DANS le bouton, comme l'affichage de « Recycler » du jeu :
#     Rafistoler [icône de la pièce]  2 [icône de pièce méca]
# (un Button tout seul n'a qu'un texte et UNE icône)
var _joker_texte: Label
var _joker_piece: TextureRect
var _joker_prix: Label
var _joker_meca: TextureRect


func _creer_contenu_joker() -> void:
	var rangee = HBoxContainer.new()
	rangee.anchor_right = 1.0
	rangee.anchor_bottom = 1.0
	rangee.alignment = BoxContainer.ALIGN_CENTER
	rangee.add_constant_override("separation", 8)
	rangee.mouse_filter = MOUSE_FILTER_IGNORE
	_joker.add_child(rangee)
	var police = _joker.get_font("font")
	var taille = Vector2(police.get_height(), police.get_height())
	_joker_texte = Label.new()
	_joker_piece = TextureRect.new()
	_joker_prix = Label.new()
	_joker_meca = TextureRect.new()
	_joker_meca.texture = load(PIECES.ICONE_JOKER)
	for l in [_joker_texte, _joker_prix]:
		l.add_font_override("font", police)
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		l.mouse_filter = MOUSE_FILTER_IGNORE
	for t in [_joker_piece, _joker_meca]:
		t.expand = true
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.rect_min_size = taille
		t.size_flags_vertical = SIZE_SHRINK_CENTER
		t.mouse_filter = MOUSE_FILTER_IGNORE
	for n in [_joker_texte, _joker_piece, _joker_prix, _joker_meca]:
		rangee.add_child(n)
	_joker.text = ""


# Met à jour le bouton « Rafistoler » ; grisé si on ne peut pas (pas de
# pièce choisie, pièce réparée, pas assez de pièces mécas)
func _maj_joker() -> void:
	var normal = false
	var fini = PIECES.total(player_index) >= PIECES.POINTS_PAR_PIECE * PIECES.PIECES.size()
	# Mecha fini : « Rafistoler » ne sert plus à rien, on le retire, ainsi
	# que la fin de la règle qui en parle. Le focus est recâblé sans lui.
	# (RichTextLabel, pour l'icône de pièce méca ; [center] = centré)
	_regle.bbcode_text = "[center]" + _avec_icones(tr("ETHMC_FENETRE_REGLE_FINI" if fini else "ETHMC_FENETRE_REGLE")) + "[/center]"
	if fini:
		if _joker.visible:
			if _joker.has_focus():
				_fermer.grab_focus()
			_joker.hide()
			_enfermer_focus()
		return
	if not _joker.visible:
		_joker.show()
		_enfermer_focus()
	if _piece_choisie < 0 or PIECES.est_reparee(player_index, _piece_choisie):
		_joker_texte.text = tr("ETHMC_JOKER_CHOISIR")
	else:
		normal = true
		_joker_texte.text = tr("ETHMC_JOKER_COURT")
		_joker_piece.texture = PIECES.icone(_piece_choisie)
		_joker_prix.text = str(PIECES.cout_joker(player_index))
	for n in [_joker_piece, _joker_prix, _joker_meca]:
		n.visible = normal
	_joker.disabled = not PIECES.peut_joker(player_index, _piece_choisie)
	# Couleur du texte : la même que le bouton l'aurait (grisé, survolé…)
	var nom_couleur = "font_color"
	if _joker.disabled:
		nom_couleur = "font_color_disabled"
	elif _joker.pressed:
		nom_couleur = "font_color_pressed"
	elif _joker.has_focus():
		nom_couleur = "font_color_focus"
	elif _joker.is_hovered():
		nom_couleur = "font_color_hover"
	var couleur = _joker.get_color(nom_couleur)
	for l in [_joker_texte, _joker_prix]:
		l.add_color_override("font_color", couleur)
	# Les icônes s'estompent aussi quand le bouton est grisé
	for t in [_joker_piece, _joker_meca]:
		t.modulate.a = 0.5 if _joker.disabled else 1.0


func _on_anneau_presse(anneau) -> void:
	if PIECES.est_reparee(player_index, anneau.piece):
		return
	_choisir_piece(anneau.piece)
	_maj_joker()


func _choisir_piece(piece: int) -> void:
	_piece_choisie = piece
	for anneau in _anneaux:
		anneau.choisi = anneau.piece == piece


# La pièce pas encore réparée qui a le moins de points (-1 si tout est fini)
func _piece_la_moins_avancee() -> int:
	var meilleure = -1
	for piece in PIECES.PIECES.size():
		if PIECES.est_reparee(player_index, piece):
			continue
		if meilleure < 0 or PIECES.nombre(player_index, piece) < PIECES.nombre(player_index, meilleure):
			meilleure = piece
	return meilleure


func _on_assembler() -> void:
	if STADES.assemblage_pret(player_index):
		emit_signal("assembler_demande", player_index)


# Manette : le bouton Assembler est en haut. Depuis les anneaux du haut,
# flèche haut -> Assembler (s'il est affiché) ; depuis Assembler, flèche
# bas -> anneau en haut à droite.
func _maj_focus_assembler() -> void:
	var haut_gauche = _anneaux[PIECES_GAUCHE[0]]
	var haut_droite = _anneaux[PIECES_DROITE[0]]
	for a in [haut_gauche, haut_droite]:
		a.focus_neighbour_top = (_assembler if _assembler.visible else a).get_path()
	for cote in [MARGIN_LEFT, MARGIN_TOP, MARGIN_RIGHT]:
		_assembler.set_focus_neighbour(cote, _assembler.get_path())
	_assembler.focus_neighbour_bottom = haut_droite.get_path()


func _on_joker() -> void:
	if not PIECES.peut_joker(player_index, _piece_choisie):
		return
	var etait_pret = _assembler.visible
	PIECES.utiliser_joker(player_index, _piece_choisie)
	a_change = true
	# Pièce tout juste finie : on vise la suivante la moins avancée
	if PIECES.est_reparee(player_index, _piece_choisie):
		_choisir_piece(_piece_la_moins_avancee())
	SoundManager.play(SON_JOKER, 0, 0.1, true)
	_rafraichir()
	# Ce rafistolage débloque un MK : on va directement sur « Assembler »
	# (comme à l'ouverture de la fenêtre), plus besoin de fermer/rouvrir
	if _assembler.visible and not etait_pret:
		Utils.focus_player_control(_assembler, player_index)
	# La fiche de la pièce, si elle est ouverte, montre le joker
	if _anneau_fiche != null:
		_montrer_fiche(_anneau_fiche)


# La jauge suit le vrai % en douceur (si le % bouge pendant que la fenêtre
# est ouverte, par exemple avec les touches de test + / -)
func _process(delta: float) -> void:
	if not visible:
		return
	# Le nombre de pièces mécas peut changer fenêtre ouverte (touche de
	# triche) : le bouton Rafistoler se remet à jour à chaque image
	_maj_joker()
	var vrai = float(STADES.reparation(player_index))
	if abs(_affichee - vrai) > 0.01:
		_affichee = lerp(_affichee, vrai, min(1.0, delta * VITESSE_JAUGE))
		if abs(_affichee - vrai) < 0.05:
			_affichee = vrai
		_appliquer_jauge()


func _appliquer_jauge() -> void:
	var p = _affichee / 100.0
	_materiau.set_shader_param("progression", p)
	_barre.valeur = _affichee
	# Même calcul que le shader (sans l'ondulation) pour placer les
	# étincelles sur la ligne de réparation
	var haut = _materiau.get_shader_param("haut_dessin")
	var bas = _materiau.get_shader_param("bas_dessin")
	if haut == null:
		haut = 0.05
	if bas == null:
		bas = 0.91
	var y = lerp(bas, haut, p) * _mecha.rect_size.y
	_etincelles.position = Vector2(_mecha.rect_size.x / 2.0, y)
	_etincelles.emitting = p > 0.001 and p < 0.999


# ---------------------------------------------------------------------------
#  Fiche d'une pièce (survol / sélection d'un anneau)
# ---------------------------------------------------------------------------
func _montrer_fiche(anneau) -> void:
	_anneau_fiche = anneau
	var piece: int = anneau.piece

	# On vide la fiche précédente
	for enfant in _info_colonne.get_children():
		_info_colonne.remove_child(enfant)
		enfant.queue_free()

	# Le nom de la pièce, en jaune
	var nom = _label(tr(PIECES.NOMS[piece]), JAUNE)
	_info_colonne.add_child(nom)

	# Ses points
	var points = PIECES.nombre(player_index, piece)
	var etat: Label
	if points >= PIECES.POINTS_PAR_PIECE:
		etat = _label(tr("ETHMC_PIECE_REPAREE"), ANNEAU.COULEUR_FINI)
	else:
		etat = _label(tr("ETHMC_PIECE_POINTS").format([points, PIECES.POINTS_PAR_PIECE]), Color.white)
	_info_colonne.add_child(etat)
	# Le bonus de la pièce, qui grandit à chaque point (vert, ou gris tant
	# qu'il vaut 0)
	var couleur_bonus = ANNEAU.COULEUR_FINI if points > 0 else Color(0.6, 0.6, 0.6)
	_info_colonne.add_child(_label(tr("ETHMC_BONUS_ACTIF").format([PIECES.texte_bonus(piece, points)]), couleur_bonus))

	# Les objets installés, regroupés (« Casque ×2 »), dans l'ordre où ils
	# ont été installés. Un Dictionary de Godot garde l'ordre d'ajout.
	var comptes = {}
	for id in PIECES.installes(player_index)[piece]:
		comptes[id] = comptes.get(id, 0) + 1
	if comptes.empty():
		_info_colonne.add_child(_label(tr("ETHMC_PIECE_VIDE"), Color(0.6, 0.6, 0.6)))
	for id in comptes:
		if id == PIECES.ID_JOKER:
			var texte_joker = tr("ETHMC_JOKER_NOM")
			if comptes[id] > 1:
				texte_joker += " ×%d" % comptes[id]
			texte_joker += "  (+%d)" % comptes[id]
			_info_colonne.add_child(_ligne(load(PIECES.ICONE_JOKER), texte_joker))
			continue
		var objet = PIECES.objet_par_id(id)
		if objet == null:
			continue
		_info_colonne.add_child(_ligne_objet(objet, comptes[id]))

	_infobulle.show()
	# Taille = la plus petite qui contient tout, puis position à côté de
	# l'anneau (après le calcul de la taille, d'où le call_deferred)
	_infobulle.rect_size = Vector2.ZERO
	call_deferred("_placer_fiche")


func _placer_fiche() -> void:
	if _anneau_fiche == null or not _infobulle.visible:
		return
	_infobulle.rect_size = _infobulle.get_combined_minimum_size()
	var r: Rect2 = _anneau_fiche.get_global_rect()
	var taille = _infobulle.rect_size
	# La fiche reste DANS la fenêtre (plein écran en solo, la colonne du
	# joueur en coop : elle ne déborde pas chez le voisin)
	var zone: Rect2 = get_global_rect()
	# À droite des anneaux de gauche, à gauche des anneaux de droite
	var x = r.end.x + 10
	if _anneau_fiche.piece in PIECES_DROITE:
		x = r.position.x - taille.x - 10
	var y = r.position.y + r.size.y / 2.0 - taille.y / 2.0
	x = clamp(x, zone.position.x, max(zone.position.x, zone.end.x - taille.x))
	y = clamp(y, zone.position.y, max(zone.position.y, zone.end.y - taille.y))
	_infobulle.rect_global_position = Vector2(x, y)


func _cacher_fiche(anneau) -> void:
	# On ne cache que si c'est bien la fiche de CET anneau (la souris a pu
	# passer directement d'un anneau à un autre)
	if anneau != _anneau_fiche:
		return
	# Encore sélectionné à la manette ou encore survolé : on garde
	if anneau.has_focus() or anneau._survole or anneau._selectionne:
		return
	_anneau_fiche = null
	_infobulle.hide()


func _label(texte: String, couleur: Color) -> Label:
	var l = Label.new()
	l.text = texte
	l.add_font_override("font", POLICE_FICHE)
	l.add_color_override("font_color", couleur)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l


# Une ligne de la fiche : icône de l'objet + « Nom ×2 (+4) »
func _ligne_objet(objet, nombre: int) -> HBoxContainer:
	var texte = tr(objet.name)
	if nombre > 1:
		texte += " ×%d" % nombre
	texte += "  (+%d)" % (PIECES.points_objet(objet) * nombre)
	return _ligne(objet.get_icon(), texte)


# Une ligne de la fiche : une icône + un texte
func _ligne(icone: Texture, texte: String) -> HBoxContainer:
	var ligne = HBoxContainer.new()
	ligne.add_constant_override("separation", 8)
	ligne.mouse_filter = MOUSE_FILTER_IGNORE
	var image = TextureRect.new()
	image.texture = icone
	image.expand = true
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.rect_min_size = Vector2(36, 36)
	image.mouse_filter = MOUSE_FILTER_IGNORE
	ligne.add_child(image)
	var l = _label(texte, Color.white)
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	ligne.add_child(l)
	return ligne


# ---------------------------------------------------------------------------
#  Fermeture
# ---------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if visible and Utils.is_player_cancel_pressed(event, player_index):
		get_tree().set_input_as_handled()
		_on_fermer()


func _on_fermer() -> void:
	_infobulle.hide()
	emit_signal("fermee", player_index)
