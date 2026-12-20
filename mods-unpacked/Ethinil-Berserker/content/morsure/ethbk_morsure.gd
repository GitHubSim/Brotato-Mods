extends Node2D

# =============================================================================
#  LA MORSURE DE FIN DE VAGUE : la hache-démon se paie.
#
#  À la fin de la vague N, chaque Berserker vivant perd N PV Max. S'il n'a
#  pas plus de N PV Max, elle le tue (décision d'Ethinil).
#
#  Ce nœud ne fait que l'ANIMATION et le paiement ; c'est extensions/main.gd
#  qui le crée au moment où le chrono tombe à 0, attend le signal « finie »,
#  tue ceux qui n'ont pas pu payer, puis rend la main au jeu.
#
#  Déroulé (environ 2,5 s) :
#    1. le crâne de la jauge s'envole en courbe vers le bout de la barre de vie
#    2. il se tourne et ouvre la gueule (images 2 et 3)
#    3. il mord (images 4 et 5) : son, gerbe rouge, le bout de la barre
#       (cadre compris) disparaît avec une trace de dents
#       (ethbk_morsure_barre.shader), et le texte « PV / PV Max » se
#       recentre sur ce qui reste
#    4. il rit (mâchoire qui claque, son du rire), puis revient à la jauge
#  La barre RESTE mordue jusqu'à la fin de la scène de combat (choix
#  d'Ethinil, 27/11) : on la voit encore pendant la récolte et l'écran des
#  améliorations. On ne la répare pas : le jeu recrée toute la scène de
#  combat (et donc une barre neuve) à la vague suivante, après la boutique.
#
#  Godot :
#  - Deux moments (choisis par main.gd) : pendant la récolte de fin de vague
#    (normal, sans pause), ou AVANT la fin de vague, jeu en pause, quand la
#    morsure va tuer (pour que la mort compte avant la victoire).
#  - PAUSE_MODE_PROCESS : ce nœud continue de tourner même en pause
#    (get_tree().paused = true). Unity : Time.unscaledDeltaTime pendant un
#    timeScale = 0.
#  - On est enfant du calque UI (CanvasLayer) : nos positions sont dans les
#    mêmes coordonnées que la barre de vie et la jauge (get_global_rect()).
#  - L'animation est écrite « à la main » dans _process : un temps _t qui
#    avance, et chaque étape commence à un moment fixé (constantes T_…).
#    C'est l'équivalent d'une timeline, en code.
# =============================================================================

signal finie

const CROCS = [
	preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_croc_1.png"),   # de face (comme sur la jauge)
	preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_croc_2.png"),   # se tourne
	preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_croc_3.png"),   # gueule grande ouverte
	preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_croc_4.png"),   # se referme
	preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_croc_5.png"),   # gueule fermée
]
const SHADER_MORSURE = preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_morsure_barre.shader")
const IMPACT = preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_croc_impact.png")
const SON_MORSURE = preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_morsure.mp3")
const SON_RIRE = preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_rire.mp3")

# 27/11 : les PV Max croqués NOURRISSENT la hache-démon (1 PV = 1 âme, plafonné
# au seuil comme les autres âmes). Ethinil mourait souvent vers la vague 8
# avant d'atteindre le T2. Mettre MORSURE_NOURRIT à false pour revenir en
# arrière.
const ETHBK_EVOLUTION_MORSURE = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const MORSURE_NOURRIT = true

# Le minutage, en secondes depuis le début
# (27/11 : vol plus lent et plus courbé, attente avant de mordre réduite)
const T_ARRIVEE = 1.15   # le crâne arrive au bout de la barre (avant : 0,85)
const T_MORSURE = 1.29   # la mâchoire se ferme : on paie (avant : 0,30 s d'attente, maintenant 0,14 s)
const T_RIRE = 1.44      # il rit
const T_DEPART = 1.99    # il repart vers la jauge
const T_DEPOT = 2.64     # il arrive À CÔTÉ de la jauge et y dépose le « +N »
const T_FIN = 3.04       # fin : il a regagné sa place sur la jauge en s'effaçant, le jeu reprend
# Taille du crâne (ses images font 220 px) : petit comme sur la jauge au
# départ, plus gros pour mordre
const ECHELLE_JAUGE = 0.29
const ECHELLE_MORSURE = 0.42
# Écart de la courbe du vol, en pixels (0 = ligne droite)
const COURBE = 190.0   # avant : 150
# Où est le crâne dans l'image de la jauge, en part de sa taille
const CRANE_SUR_JAUGE = Vector2(0.19, 0.38)
# Distance entre le bout mordu de la barre et le centre du crâne
const RECUL_CRANE = 42.0
# Le gros « croc » unique (27/11) : il recule de ELAN px en ouvrant la gueule
# et gonfle de GONFLE (0,12 = +12 %), puis bondit de BOND px dans la barre
# et s'écrase de ECRASE en DUREE_CLAQUE s
const ELAN = 10.0
const GONFLE = 0.12
const BOND = 16.0
const ECRASE = 0.18
const DUREE_CLAQUE = 0.12
# Durée du « coup de dent » dans la barre
const DUREE_ARRACHE = 0.08

var _main = null
# Une fiche par Berserker mordu : { p, player, prix, avant, mortel } donnés
# par main.gd, complétés ici (crâne, points du vol, morceau de barre…)
var _victimes: Array = []
var _t: float = 0.0
var _a_mordu = false
var _a_ri = false
var _fini = false


var _pause = false


func init(main, victimes: Array, avec_pause: bool) -> void:
	_main = main
	_victimes = victimes
	_pause = avec_pause


func _ready() -> void:
	pause_mode = Node.PAUSE_MODE_PROCESS
	if _pause:
		get_tree().paused = true
	for v in _victimes:
		_preparer(v)


# Calcule le trajet du crâne de ce joueur et crée ses images
func _preparer(v: Dictionary) -> void:
	var ui = _main._players_ui[v.p]
	var barre: Control = ui.life_bar
	var rb: Rect2 = barre.get_global_rect()
	var ecran = get_viewport_rect().size
	# J2 / J4 (à droite de l'écran) : on mord le bout de la barre côté
	# centre de l'écran, donc le bout GAUCHE, et le crâne regarde à droite.
	# Les images regardent à gauche : flip_h les retourne.
	v["a_droite"] = (rb.position.x + rb.size.x / 2.0) > ecran.x / 2.0
	var y = rb.position.y + rb.size.y / 2.0
	v["point"] = Vector2(rb.position.x + 10.0, y) if v.a_droite else Vector2(rb.end.x - 10.0, y)
	v["cible"] = v.point + Vector2(-RECUL_CRANE if v.a_droite else RECUL_CRANE, -6.0)
	v["depart"] = _crane_de_la_jauge(v.p, rb)
	# Où le « +N » éclate : JUSTE À CÔTÉ de la jauge (à droite, à gauche pour
	# les barres de droite en coop), pour qu'on le lise bien
	# Le crâne revient d'abord JUSTE À CÔTÉ de la jauge (à droite ; à gauche
	# pour les barres de droite en coop) : il y dépose le « +N », puis
	# regagne sa place sur la jauge en s'effaçant
	var cote_libre = Vector2(-1.0 if v.a_droite else 1.0, 0.0)
	var rj = _rect_jauge(v.p)
	if typeof(rj) != TYPE_RECT2:
		v["depot"] = v.depart + cote_libre * ECART_DEPOT
	else:
		var y_jauge = rj.position.y + rj.size.y / 2.0
		v["depot"] = Vector2(rj.position.x - ECART_DEPOT, y_jauge) if v.a_droite else Vector2(rj.end.x + ECART_DEPOT, y_jauge)
	v["fin_plus"] = v.depot + cote_libre * ECART_GAIN

	# Point de contrôle de la courbe (courbe de Bézier) : au milieu du
	# trajet, décalé sur le côté, vers le centre de l'écran
	var milieu = (v.depart + v.cible) / 2.0
	var direction = (v.cible - v.depart).normalized()
	var cote = Vector2(-direction.y, direction.x)
	if cote.dot(ecran / 2.0 - milieu) < 0.0:
		cote = -cote
	v["controle"] = milieu + cote * COURBE

	var crane = Sprite.new()
	crane.texture = CROCS[0]
	crane.flip_h = v.a_droite
	crane.position = v.depart
	crane.scale = Vector2.ONE * ECHELLE_JAUGE
	add_child(crane)
	v["crane"] = crane

	var impact = Sprite.new()
	impact.texture = IMPACT
	impact.flip_h = v.a_droite
	impact.position = v.point
	impact.visible = false
	add_child(impact)
	v["impact"] = impact


# Le crâne dessiné sur la jauge d'âmes de ce joueur (indicateur maison,
# reconnu à sa variable « _ames_lave »). Pas de jauge visible : on part
# juste sous la barre de vie.
func _crane_de_la_jauge(p: int, rect_barre: Rect2) -> Vector2:
	var r = _rect_jauge(p)
	# typeof (et pas « r != null ») : Godot 3 refuse de comparer un Rect2
	# avec null
	if typeof(r) == TYPE_RECT2:
		return r.position + CRANE_SUR_JAUGE * r.size
	return Vector2(rect_barre.position.x + 40.0, rect_barre.end.y + 60.0)


# Le rectangle (à l'écran) de la jauge d'âmes de ce joueur, ou null
func _rect_jauge(p: int):
	for noeud in get_tree().get_nodes_in_group("ethtr_indicateurs"):
		if not is_instance_valid(noeud) or noeud.get("_ames_lave") == null:
			continue
		if noeud._player_index != p or not noeud.visible:
			continue
		return noeud.get_global_rect()
	return null


func _process(delta: float) -> void:
	_t += delta
	if _fini:
		# Le jeu a déjà repris : il ne reste que le « +N » qui éclate sur la
		# jauge, puis on disparaît
		for v in _victimes:
			_animer_gain(v)
		if _t >= max(T_FIN, T_DEPOT + DUREE_ECLAT):
			queue_free()
		return
	for v in _victimes:
		_animer(v)
	if not _a_mordu and _t >= T_MORSURE:
		_a_mordu = true
		SoundManager.play(SON_MORSURE, 0, 0, true)
		for v in _victimes:
			_mordre(v)
	if not _a_ri and _t >= T_RIRE:
		_a_ri = true
		# Le rire dure ~2,6 s : il continue pendant que le jeu reprend
		# (SoundManager tourne même en pause)
		SoundManager.play(SON_RIRE, 0, 0, true)
	if _a_mordu:
		for v in _victimes:
			_animer_chiffre(v)
	if _t >= T_DEPART:
		for v in _victimes:
			_animer_gain(v)
	if _t >= T_FIN:
		_terminer()


# Position et image du crâne selon le moment
func _animer(v: Dictionary) -> void:
	var crane: Sprite = v.crane
	if _t < T_ARRIVEE:
		# 1. Le vol aller, en douceur (smoothstep : lent, rapide, lent)
		var k = _t / T_ARRIVEE
		k = k * k * (3.0 - 2.0 * k)
		crane.texture = CROCS[0]
		crane.position = _bezier(v.depart, v.controle, v.cible, k)
		crane.scale = Vector2.ONE * lerp(ECHELLE_JAUGE, ECHELLE_MORSURE, k)
	elif _t < T_MORSURE:
		# 2. Il se tourne, puis ouvre grand en prenant son élan : il gonfle
		# un peu (l'anticipation, comme un coup de poing qu'on arme)
		var k = (_t - T_ARRIVEE) / (T_MORSURE - T_ARRIVEE)
		crane.position = v.cible - Vector2(-1.0 if not v.a_droite else 1.0, 0.0) * ELAN * k
		crane.texture = CROCS[1] if k < 0.5 else CROCS[2]
		crane.scale = Vector2.ONE * ECHELLE_MORSURE * (1.0 + GONFLE * k)
	elif _t < T_RIRE:
		# 3. LA morsure : un seul gros « croc ». Il se jette sur la barre et
		# claque la mâchoire d'un coup ; il s'écrase puis reprend sa taille
		# (comme le son : un seul croc)
		var k = clamp((_t - T_MORSURE) / DUREE_CLAQUE, 0.0, 1.0)
		crane.position = v.cible + Vector2(-1.0 if not v.a_droite else 1.0, 0.0) * BOND * (1.0 - k)
		crane.texture = CROCS[3] if _t < T_MORSURE + 0.03 else CROCS[4]
		crane.scale = Vector2(1.0 + ECRASE * (1.0 - k), 1.0 - ECRASE * (1.0 - k)) * ECHELLE_MORSURE
	elif _t < T_DEPART:
		# 4. Le rire : la gueule reste fermée (pas de claquements : il n'y a
		# eu qu'un croc), la tête tremble de rire
		crane.position = v.cible + Vector2(rand_range(-2.0, 2.0), rand_range(-2.0, 2.0))
		crane.texture = CROCS[4]
		crane.scale = Vector2.ONE * ECHELLE_MORSURE
	elif _t < T_DEPOT:
		# 5. Retour, en courbe, jusqu'À CÔTÉ de la jauge (il porte le « +N »)
		var k = clamp((_t - T_DEPART) / (T_DEPOT - T_DEPART), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		crane.texture = CROCS[1] if k < 0.25 else CROCS[0]
		crane.position = _bezier(v.cible, v.controle, v.depot, k)
		crane.scale = Vector2.ONE * lerp(ECHELLE_MORSURE, ECHELLE_JAUGE, k)
		crane.modulate.a = 1.0
	else:
		# 6. Le « +N » est déposé : il regagne sa place sur la jauge en
		# s'effaçant
		var k = clamp((_t - T_DEPOT) / (T_FIN - T_DEPOT), 0.0, 1.0)
		crane.texture = CROCS[0]
		crane.position = v.depot.linear_interpolate(v.depart, k)
		crane.scale = Vector2.ONE * ECHELLE_JAUGE
		crane.modulate.a = 1.0 - k

	# Le coup de dent : la barre se fait arracher en DUREE_ARRACHE secondes
	if v.has("materiau"):
		var k_dent = clamp((_t - T_MORSURE) / DUREE_ARRACHE, 0.0, 1.0)
		v.materiau.set_shader_param("garde", lerp(1.0, v.garde, k_dent))

	# La gerbe rouge : un « pop » pendant 0,3 s après la morsure
	var impact: Sprite = v.impact
	var depuis = _t - T_MORSURE
	impact.visible = depuis >= 0.0 and depuis < 0.3
	if impact.visible:
		impact.scale = Vector2.ONE * (0.6 + 0.6 * sin(depuis / 0.3 * PI))
		impact.modulate.a = 1.0 - depuis / 0.3


# Courbe de Bézier quadratique : de a à c en passant « vers » b
func _bezier(a: Vector2, b: Vector2, c: Vector2, k: float) -> Vector2:
	var ab = a.linear_interpolate(b, k)
	var bc = b.linear_interpolate(c, k)
	return ab.linear_interpolate(bc, k)


# La hache-démon se paie : N PV Max en moins, la barre se met à jour
func _mordre(v: Dictionary) -> void:
	var joueur = v.player
	if not is_instance_valid(joueur):
		return
	var ui = _main._players_ui[v.p]
	# Dans les données de la partie (comme le prix de l'évolution). v.prix
	# est en PV Max AFFICHÉS : on retire la part « de base » qui fait perdre
	# exactement ça, gain de PV Max compris (pv_max_de_base)
	RunData.remove_stat(Keys.stat_max_hp_hash, ETHBK_EVOLUTION_MORSURE.pv_max_de_base(v.p, v.prix), v.p)
	# La dette de sang de la vague est payée avec cette morsure
	ETHBK_EVOLUTION_MORSURE.remettre_dette_a_zero(v.p)
	# Ce qu'elle a croqué remplit sa jauge d'âmes (pas si la morsure tue)
	# On garde le gain RÉEL (le plafond au seuil peut le réduire) pour le
	# « +N » du retour
	v["gain"] = 0
	if MORSURE_NOURRIT and not v.mortel:
		var avant = ETHBK_EVOLUTION_MORSURE.ames(v.p)
		ETHBK_EVOLUTION_MORSURE.ajouter_ames(v.p, v.prix)
		v["gain"] = ETHBK_EVOLUTION_MORSURE.ames(v.p) - avant
	if v.mortel:
		# Il n'a pas de quoi payer : barre vide. main.gd le tue ensuite.
		ui.life_bar.update_value(0, 1)
		ui.life_label.text = "0 / 0"
	else:
		# Sur la patate en jeu (le jeu la recrée à la prochaine vague avec
		# les nouvelles stats ; ici c'est pour l'affichage tout de suite)
		joueur.max_stats.health = int(max(1, joueur.max_stats.health - v.prix))
		joueur.current_stats.health = int(min(joueur.current_stats.health, joueur.max_stats.health))
		ui.update_hud(joueur)
	_arracher_morceau(v, ui)
	_afficher_chiffre(v, ui)


# LE CHIFFRE MANGÉ (27/11) : « -N » en rouge qui jaillit à côté du crâne,
# côté écran libre (à droite pour une barre à gauche de l'écran, à gauche en
# coop pour les barres de droite), file sur le côté et s'efface. Pas vers le
# haut : la barre de vie est tout en haut de l'écran. Même police que le
# texte de la barre de vie.
const DUREE_CHIFFRE = 1.2
const ECART_CHIFFRE = 58.0       # distance entre le centre du crâne et le chiffre
const GLISSE_CHIFFRE = 60.0      # distance parcourue sur le côté

func _afficher_chiffre(v: Dictionary, ui) -> void:
	var chiffre = Label.new()
	chiffre.text = "-%d" % v.prix
	var police = ui.life_label.get_font("font")
	if police != null:
		chiffre.add_font_override("font", police)
	chiffre.add_color_override("font_color", ProgressData.settings.color_negative)
	chiffre.add_color_override("font_outline_modulate", Color.black)
	add_child(chiffre)
	chiffre.rect_size = chiffre.get_minimum_size()
	# À côté du crâne, vers l'extérieur de la barre
	v["chiffre"] = chiffre
	v["chiffre_sens"] = Vector2(-1.0 if v.a_droite else 1.0, 0.0)
	v["chiffre_depart"] = v.cible + v.chiffre_sens * (ECART_CHIFFRE + chiffre.rect_size.x / 2.0) - chiffre.rect_size / 2.0
	chiffre.rect_position = v.chiffre_depart
	chiffre.rect_pivot_offset = chiffre.rect_size / 2.0


func _animer_chiffre(v: Dictionary) -> void:
	if not v.has("chiffre") or not is_instance_valid(v.chiffre):
		return
	var k = clamp((_t - T_MORSURE) / DUREE_CHIFFRE, 0.0, 1.0)
	# Il part vite puis ralentit (ease out), grossit un instant, s'efface
	var file = 1.0 - (1.0 - k) * (1.0 - k)
	v.chiffre.rect_position = v.chiffre_depart + v.chiffre_sens * GLISSE_CHIFFRE * file
	v.chiffre.rect_scale = Vector2.ONE * (1.0 + 0.5 * max(0.0, 1.0 - k * 6.0))
	v.chiffre.modulate.a = 1.0 - clamp((k - 0.6) / 0.4, 0.0, 1.0)


# LE CHIFFRE DONNÉ (27/11) : au retour, le crâne porte un « +N » rouge
# (28/11 : avant orange lave ; maintenant le rouge du Berserker)
# (ce que la morsure a donné à la hache-démon) jusqu'À CÔTÉ de la jauge (à
# droite ; à gauche pour les barres de droite en coop), l'y dépose, et le
# chiffre éclate : il grossit et s'efface, pendant que le crâne regagne sa
# place sur la jauge. N = âmes vraiment ajoutées (le
# plafond au seuil peut réduire). Rien si 0 (jauge déjà pleine).
const COULEUR_GAIN = Color(1.0, 0.122, 0.31)   # le rouge du Berserker (signature_palette.tres)
const ECART_GAIN = 34.0          # distance entre le crâne et le chiffre
const ECART_DEPOT = 30.0         # où le crâne s'arrête, à côté du bord de la jauge
const DUREE_ECLAT = 0.5          # l'éclat sur la jauge, après le retour

func _animer_gain(v: Dictionary) -> void:
	if v.get("gain", 0) <= 0:
		return
	if not v.has("plus"):
		var plus = Label.new()
		plus.text = "+%d" % v.gain
		var police = _main._players_ui[v.p].life_label.get_font("font")
		if police != null:
			plus.add_font_override("font", police)
		plus.add_color_override("font_color", COULEUR_GAIN)
		plus.add_color_override("font_outline_modulate", Color.black)
		add_child(plus)
		plus.rect_size = plus.get_minimum_size()
		plus.rect_pivot_offset = plus.rect_size / 2.0
		v["plus"] = plus
	var plus: Label = v.plus
	if not is_instance_valid(plus):
		return
	# Du côté du centre de l'écran (comme le « -N »)
	var cote = Vector2(-1.0 if v.a_droite else 1.0, 0.0)
	if _t < T_DEPOT:
		# Le crâne le porte : il voyage à côté de lui
		plus.rect_position = v.crane.position + cote * ECART_GAIN - plus.rect_size / 2.0
		plus.rect_scale = Vector2.ONE
		plus.modulate.a = 1.0
	else:
		# Déposé à côté de la jauge : il éclate (grossit et s'efface) pendant
		# que le crâne repart à sa place
		var k = clamp((_t - T_DEPOT) / DUREE_ECLAT, 0.0, 1.0)
		plus.rect_position = v.fin_plus - plus.rect_size / 2.0
		plus.rect_scale = Vector2.ONE * (1.0 + 0.6 * k)
		plus.modulate.a = 1.0 - k


# Le bout mordu de la barre disparaît (shader : fond, rouge ET cadre, avec
# une trace de dents), le texte se recentre sur ce qui reste
func _arracher_morceau(v: Dictionary, ui) -> void:
	var barre: Control = ui.life_bar
	var largeur_barre = max(1.0, barre.rect_size.x)
	var utile = largeur_barre - 24.0   # sans le cadre
	var part = 1.0 if v.mortel else float(v.prix) / max(1.0, float(v.avant))
	# Ce qu'on arrache : la part des PV Max perdus, + le bord du cadre
	var largeur = clamp(utile * part, 14.0, utile) + 12.0

	var materiau = ShaderMaterial.new()
	materiau.shader = SHADER_MORSURE
	materiau.set_shader_param("depuis_gauche", v.a_droite)
	materiau.set_shader_param("garde", 1.0)
	v["materiau_avant"] = barre.material
	barre.material = materiau
	v["materiau"] = materiau
	v["barre"] = barre
	v["garde"] = 1.0 - largeur / largeur_barre

	# La gerbe rouge jaillit du bord mordu, vers le reste de la barre
	var r: Rect2 = barre.get_global_rect()
	var bord_x = r.position.x + (largeur if v.a_droite else largeur_barre - largeur)
	var bord = Vector2(bord_x, r.position.y + r.size.y / 2.0)
	v.impact.position = bord + Vector2(IMPACT.get_width() / 2.0 if v.a_droite else -IMPACT.get_width() / 2.0, 0.0)

	# Le texte est dans un MarginContainer : on élargit sa marge du côté
	# mordu, il se recentre sur la partie restante
	var marge = ui.life_label.get_parent()
	v["marge"] = marge
	v["marge_nom"] = "margin_left" if v.a_droite else "margin_right"
	v["marge_avant"] = marge.get_constant(v.marge_nom)
	marge.add_constant_override(v.marge_nom, v.marge_avant + int(largeur))


func _terminer() -> void:
	_fini = true
	# On prévient main.gd tout de suite (le jeu reprend), mais ce nœud reste
	# DUREE_ECLAT s de plus pour finir le « +N » (voir _process)
	# La barre garde sa morsure (son ShaderMaterial et la marge du texte
	# restent) : voir l'en-tête. Avant le 27/11, on remettait ici
	# v.barre.material = v.materiau_avant et la marge d'origine.
	if _pause:
		get_tree().paused = false
	emit_signal("finie")
