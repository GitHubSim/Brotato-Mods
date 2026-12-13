extends Control

# =============================================================================
#  ANNONCE « quête accomplie » (mod Ethinil-Quests) : juste l'ICÔNE de la
#  quête avec sa coche verte, dans un petit cadre, à la place exacte des
#  succès du jeu (en bas à gauche), avec leur comportement recopié de
#  ui/menus/ingame/challenge_completed_ui.tscn :
#   - même ancrage (coin bas-gauche de l'écran), même marges (20 px du bord
#     gauche, 19 px du bas, 84 px de haut) ;
#   - même son à l'apparition (-5 dB, hauteur un peu au hasard), même
#     rebond (taille 0 -> 1,1 -> 0,8 -> 1 en 0,3 s, grossi depuis le coin) ;
#   - 2 secondes à l'écran (chrono figé pendant la pause, comme le jeu) ;
#   - même son et même rétrécissement au départ (1 -> 1,1 -> 0 en 0,2 s) ;
#   - une file d'attente si plusieurs quêtes finissent ensemble ; et si un
#     vrai succès du jeu est affiché, on attend qu'il soit parti.
#  COOP : chaque joueur a SA petite fenêtre, dans SON coin de l'écran,
#  juste sous (ou au-dessus de) sa barre de vie : on voit tout de suite à qui
#  est la quête, sans texte. Les joueurs à droite de l'écran l'ont alignée à
#  droite. Le rebond part alors du centre du cadre.
#  Ce n'est PAS un défi du jeu : rien n'est enregistré dans la sauvegarde.
#
#  Fabriquée en code (pas de .tscn). Unity : un prefab monté par script.
# =============================================================================

const SON_ARRIVEE = preload("res://ui/sounds/Shield 4.mp3")
const SON_DEPART = preload("res://weapons/melee_sounds/whoosh_swish_small_harsh_03.wav")
const THEME_JEU = preload("res://resources/themes/base_theme.tres")
const NOM_NOEUD = "EthqAnnonce"
const DUREE = 2.0
const COTE = 84.0          # hauteur du cadre des succès du jeu
const MARGE_GAUCHE = 20.0
const MARGE_BAS = 19.0

var _file = []          # icônes en attente
var _occupee = false
var _cadre: PanelContainer
var _icone: TextureRect


# Point d'entrée : trouve (ou crée) l'annonce dans l'interface de la scène.
# « texte » n'est plus affiché (gardé pour ne rien casser chez les autres).
static func annoncer(noeud: Node, icone: Texture, _texte: String = "", player_index: int = -1) -> void:
	var scene = noeud.get_tree().current_scene
	var parent = scene.get_node_or_null("UI") if scene != null else null
	if parent == null:
		parent = scene
	# En coop, dans le combat : une fenêtre par joueur, près de sa barre de vie
	var hud = null
	if RunData.is_coop_run and player_index >= 0 and scene != null and "_players_ui" in scene and player_index < scene._players_ui.size():
		hud = scene._players_ui[player_index].hud_container
	var nom = NOM_NOEUD if hud == null else NOM_NOEUD + str(player_index)
	var annonce = parent.get_node_or_null(nom)
	if annonce == null:
		annonce = load("res://mods-unpacked/Ethinil-Quests/content/ui/ethq_annonce.gd").new()
		annonce.name = nom
		parent.add_child(annonce)
		if hud != null:
			annonce.coller_au_hud(hud)
	annonce.ajouter(icone)


# COOP : on quitte le coin bas-gauche pour se placer près du HUD du joueur
var _hud = null

func coller_au_hud(hud: Control) -> void:
	_hud = hud
	anchor_top = 0.0
	anchor_bottom = 0.0
	_cadre.rect_position = Vector2.ZERO
	rect_pivot_offset = Vector2(COTE, COTE) / 2.0


# Sous la barre de vie (joueurs du haut) ou au-dessus (joueurs du bas),
# alignée à gauche ou à droite selon le côté de l'écran
func _placer_pres_du_hud() -> void:
	if _hud == null or not is_instance_valid(_hud):
		return
	var r: Rect2 = _hud.get_global_rect()
	var ecran = get_viewport_rect().size
	var x = r.position.x if r.position.x + r.size.x / 2.0 < ecran.x / 2.0 else r.position.x + r.size.x - COTE
	var y = r.position.y + r.size.y + 8.0 if r.position.y + r.size.y / 2.0 < ecran.y / 2.0 else r.position.y - COTE - 8.0
	rect_position = Vector2(x, y)


func _init() -> void:
	# Comme ChallengeCompletedUI : un point accroché au coin bas-gauche
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	theme = THEME_JEU
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadre = PanelContainer.new()
	_cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cadre.rect_position = Vector2(MARGE_GAUCHE, -MARGE_BAS - COTE)
	_cadre.rect_min_size = Vector2(COTE, COTE)
	add_child(_cadre)
	_icone = TextureRect.new()
	_icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icone.expand = true
	_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cadre.add_child(_icone)


func ajouter(icone: Texture) -> void:
	_file.push_back(icone)
	if not _occupee:
		_suivante()


func _suivante() -> void:
	if _file.empty():
		_occupee = false
		return
	_occupee = true
	# Un vrai succès du jeu à l'écran : on attend qu'il soit parti
	var scene = get_tree().current_scene
	var succes = scene.get("_challenge_completed_ui") if scene != null else null
	if succes != null and is_instance_valid(succes) and succes.visible:
		yield(succes, "finished")
		if not is_inside_tree():
			return
	_icone.texture = _file.pop_front()
	_placer_pres_du_hud()
	rect_scale = Vector2(0.01, 0.01)
	show()
	SoundManager.play(SON_ARRIVEE, -5, 0.2)
	var t = _tween()
	t.interpolate_property(self, "rect_scale", Vector2(0.01, 0.01), Vector2(1.1, 1.1), 0.1, Tween.TRANS_CUBIC)
	t.interpolate_property(self, "rect_scale", Vector2(1.1, 1.1), Vector2(0.8, 0.8), 0.1, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT, 0.1)
	t.interpolate_property(self, "rect_scale", Vector2(0.8, 0.8), Vector2(1, 1), 0.1, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT, 0.2)
	t.start()
	# false : le chrono s'arrête pendant la pause, comme le Timer du jeu
	yield(get_tree().create_timer(DUREE, false), "timeout")
	if not is_inside_tree():
		return
	SoundManager.play(SON_DEPART)
	t = _tween()
	t.interpolate_property(self, "rect_scale", Vector2(1, 1), Vector2(1.1, 1.1), 0.1)
	t.interpolate_property(self, "rect_scale", Vector2(1.1, 1.1), Vector2(0.01, 0.01), 0.1, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT, 0.1)
	t.start()
	yield(t, "tween_all_completed")
	if not is_inside_tree():
		return
	hide()
	_suivante()


func _tween() -> Tween:
	var t = Tween.new()
	add_child(t)
	t.connect("tween_all_completed", t, "queue_free")
	return t
