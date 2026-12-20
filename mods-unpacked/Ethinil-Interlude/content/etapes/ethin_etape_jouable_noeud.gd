extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_noeud.gd"

# =============================================================================
#  ÉTAPE JOUABLE (modèle de base du nœud). Un puzzle hérite de ce script,
#  réécrit jouer(delta), et appelle reussir() quand c'est résolu.
#
#  Ne pas réécrire _ready ni _process : Godot 3 appelle ceux du parent ET de
#  l'enfant. Réécrire preparer_jeu() et jouer().
# =============================================================================

const POLICE = preload("res://resources/fonts/actual/base/font_40_outline.tres")
# Après la réussite, un petit temps pour voir le résultat
const PAUSE_REUSSITE = 1.0

var _texte: Label
var _reste := 0.0
var _apres := -1.0   # -1 = on joue encore


func _ready() -> void:
	_reste = recette.time_limit
	var ecran = lecteur.ecran
	_texte = ecran.creer_texte(cadre(), POLICE, Label.ALIGN_CENTER)
	_texte.rect_size = Vector2(ecran.taille.x - 600, 110)
	# Dans la barre du haut, ou sous le numéro de vague s'il n'y en a pas
	_texte.rect_position = Vector2(300, 20.0 if ecran.barres_visibles() else 170.0)
	_afficher()
	# La caméra était ailleurs (une cinématique) : elle revient sur les
	# joueurs, sinon ils joueraient sans se voir
	lecteur.camera.rendre(0.6, true)
	preparer_jeu()


func _process(delta: float) -> void:
	if _apres >= 0.0:
		_apres -= delta
		if _apres < 0.0:
			set_process(false)
			terminer()
		return
	jouer(delta)
	if _apres >= 0.0 or recette.time_limit <= 0.0:
		return
	_reste = max(0.0, _reste - delta)
	_afficher()
	if _reste <= 0.0:
		set_process(false)
		temps_ecoule()
		terminer()


func _afficher() -> void:
	_texte.text = tr(recette.objective)
	if recette.time_limit > 0.0:
		_texte.text += "\n" + str(int(ceil(_reste)))
		if _reste <= 5.0:
			_texte.modulate = Color(ProgressData.settings.color_negative)


# --- À réécrire dans un puzzle ------------------------------------------------

func preparer_jeu() -> void:
	pass


func jouer(_delta: float) -> void:
	pass


func temps_ecoule() -> void:
	pass


# --- À appeler depuis un puzzle -----------------------------------------------

func reussir() -> void:
	if _apres >= 0.0:
		return
	_apres = PAUSE_REUSSITE
	_texte.hide()
	jouer_son(recette.success_sound)
	if recette.reward_materials > 0:
		for i in main._players.size():
			RunData.add_gold(recette.reward_materials, i)


func joueurs() -> Array:
	var vivants = []
	for joueur in main._players:
		if is_instance_valid(joueur) and not joueur.dead:
			vivants.append(joueur)
	return vivants
