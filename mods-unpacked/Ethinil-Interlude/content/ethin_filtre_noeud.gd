extends CanvasLayer

# =============================================================================
#  LE FILTRE À L'ÉCRAN : un rectangle plein écran avec le shader
#  ethin_filtre.shader. Un par scène de combat, créé par ETHIN.poser_filtre()
#  (ou par extensions/main.gd au début de chaque vague, si un filtre est
#  gardé).
#
#  Calque n° 0 : Godot dessine les calques (CanvasLayer) du plus petit numéro
#  au plus grand. Le décor du jeu est sur le -10, le monde (personnages,
#  ennemis) sur le 0, avant nous ; les chiffres de dégâts (WorldUI) sur le 1
#  et l'interface (UI) sur le 2, après nous. Le filtre voit donc le décor et
#  les personnages, rien d'autre. (Unity : l'ordre des Sorting Layers.)
#
#  Changer de filtre : appliquer(nouveau, secondes). Les forces glissent de
#  l'ancien au nouveau. Si le FILTRE change (noir et blanc -> sépia), l'ancien
#  s'efface pendant la 1re moitié, le nouveau monte pendant la 2e.
# =============================================================================

const SHADER = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_filtre.shader")
const EFFETS = ["pellicule", "glitch", "sous_eau", "vignette", "pluie", "sang", "neige"]

var _rect: ColorRect
var _matiere: ShaderMaterial
var _depart := {}
var _cible := {}
var _montre := {}   # ce qui est affiché en ce moment
var _t := 1.0
var _duree := 0.0


func _init() -> void:
	layer = 0
	# Marche aussi quand le jeu est figé (cinématique) ou en pause
	pause_mode = Node.PAUSE_MODE_PROCESS
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.anchor_right = 1.0
	_rect.anchor_bottom = 1.0
	_matiere = ShaderMaterial.new()
	_matiere.shader = SHADER
	_rect.material = _matiere
	add_child(_rect)
	_montre = _valeurs(null)
	_depart = _montre.duplicate()
	_cible = _montre.duplicate()
	_afficher(_montre)
	set_process(false)


func _ready() -> void:
	_matiere.set_shader_param("taille_ecran", get_viewport().get_visible_rect().size)


# filtre : une ressource ethin_filtre.gd, ou null (tout retirer)
func appliquer(filtre, secondes: float) -> void:
	_depart = _montre.duplicate()
	_cible = _valeurs(filtre)
	_duree = secondes
	_t = 0.0 if secondes > 0.0 else 1.0
	_mettre(_t)
	set_process(_t < 1.0)


func _process(delta: float) -> void:
	_t = min(1.0, _t + delta / _duree)
	_mettre(_t)
	if _t >= 1.0:
		set_process(false)


# Les réglages d'une ressource, sous forme de dictionnaire (null = rien)
func _valeurs(f) -> Dictionary:
	if f == null:
		return {filtre = 0, force = 0.0, teinte = Color.white, pellicule = 0.0, glitch = 0.0,
			sous_eau = 0.0, vignette = 0.0, pluie = 0.0, sang = 0.0, neige = 0.0, image = null, force_image = 0.0}
	return {filtre = f.filter, force = f.filter_strength if f.filter != 0 else 0.0,
		teinte = f.tint_color, pellicule = f.film, glitch = f.glitch, sous_eau = f.underwater,
		vignette = f.vignette, pluie = f.rain, sang = f.blood, neige = f.snow, image = f.image, force_image = f.image_opacity if f.image != null else 0.0}


func _mettre(t: float) -> void:
	# Lent au début et à la fin (« smoothstep »)
	var k = t * t * (3.0 - 2.0 * t)
	var m = {}
	for effet in EFFETS:
		m[effet] = lerp(_depart[effet], _cible[effet], k)
	_en_deux_temps(m, k, "filtre", "force")
	_en_deux_temps(m, k, "image", "force_image")
	if _depart.filtre == _cible.filtre:
		m.teinte = _depart.teinte.linear_interpolate(_cible.teinte, k)
	else:
		m.teinte = _depart.teinte if k < 0.5 else _cible.teinte
	_montre = m
	_afficher(m)


# Même filtre (ou même image) : sa force glisse. Un autre : l'ancien
# s'efface, puis le nouveau monte.
func _en_deux_temps(m: Dictionary, k: float, quoi: String, force: String) -> void:
	if _depart[quoi] == _cible[quoi]:
		m[quoi] = _cible[quoi]
		m[force] = lerp(_depart[force], _cible[force], k)
	elif k < 0.5:
		m[quoi] = _depart[quoi]
		m[force] = _depart[force] * (1.0 - 2.0 * k)
	else:
		m[quoi] = _cible[quoi]
		m[force] = _cible[force] * (2.0 * k - 1.0)


func _afficher(m: Dictionary) -> void:
	_matiere.set_shader_param("filtre", float(m.filtre))
	_matiere.set_shader_param("force_filtre", m.force)
	_matiere.set_shader_param("teinte", m.teinte)
	for effet in EFFETS:
		_matiere.set_shader_param(effet, m[effet])
	_matiere.set_shader_param("image", m.image)
	_matiere.set_shader_param("force_image", m.force_image)
	# Rien à faire : caché (le shader ne tourne plus du tout)
	var actif = m.force > 0.001 or m.force_image > 0.001
	for effet in EFFETS:
		actif = actif or m[effet] > 0.001
	_rect.visible = actif
