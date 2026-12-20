extends "res://ui/menus/run/character_selection.gd"

# =============================================================================
#  Module Heraldry (préfixe ethhd_) : sur l'écran de choix du perso, chaque
#  case montre la couleur de son extension (la « color » de son UpdateData :
#  Abyssal Terrors bleu, Primal Dread vert, VACDLT orange…, Vanilla crème).
#  Les persos de mods sans extension n'ont rien.
#
#  Deux cas (version 3, 17/12, choix d'Ethinil) :
#   - perso PAS gagné en cauchemar : un cadre simple de cette couleur
#     (StyleBoxFlat réglable dans l'Inspecteur : heraldry/ethhd_cadre.tres ;
#     le code ne change que la couleur) ;
#   - perso gagné en CAUCHEMAR : pas de cadre simple (il dépassait sous le
#     cadre du jeu), c'est le cadre cauchemar du jeu lui-même qui prend la
#     couleur. Le jeu le dessine avec une image cuivrée
#     (ui/hud/frames_character/frame_character_1.png) : une teinte
#     (modulate) MULTIPLIE les couleurs, et cuivre × bleu donnerait du marron
#     sale. On utilise donc une copie en GRIS de cette image
#     (heraldry/ethhd_cadre_cauchemar.png : même dessin, clair = blanc, noir
#     = noir) et on la teinte avec « Modulate Color » du StyleBoxTexture :
#     blanc × bleu = bleu, noir reste noir.
#  Le fond de la case (Danger max battu) ne change pas.
#
#  Quand ? Après _refresh_item_set_requirements() du jeu : il est appelé une
#  fois la grille remplie, et à chaque changement d'extension (même après
#  que le module Roster a refait la grille). Le jeu ne repose le style du
#  cadre cauchemar qu'à la création de la case (InventoryElement.set_element
#  → update_background_color) : notre couleur reste.
# =============================================================================

const ETHHD_ROSTER = preload("res://mods-unpacked/Ethinil-BrotatoTweakSuite/roster/ethro_roster.gd")
const ETHHD_CADRE = preload("res://mods-unpacked/Ethinil-BrotatoTweakSuite/heraldry/ethhd_cadre.tres")
const ETHHD_NOM = "EthhdCadre"
const ETHHD_IMAGE_CAUCHEMAR = preload("res://mods-unpacked/Ethinil-BrotatoTweakSuite/heraldry/ethhd_cadre_cauchemar.png")
# Méta posée sur une case dont on a déjà coloré le cadre cauchemar
const ETHHD_META_CAUCHEMAR = "ethhd_cauchemar_colore"

# Un style par extension (clé : id de l'extension), pour ne pas en
# fabriquer un par case
var _ethhd_styles: = {}
var _ethhd_styles_cauchemar: = {}


func _refresh_item_set_requirements() -> void:
	._refresh_item_set_requirements()
	ethhd_colorier()


func ethhd_colorier() -> void:
	for inventaire in _get_inventories():
		for case in inventaire.get_children():
			if not case is InventoryElement or case.is_random:
				continue
			if not case.item is CharacterData:
				continue
			var extension = ETHHD_ROSTER.extension_du_perso(case.item)
			if extension == null:
				continue
			var cauchemar = case.get_node_or_null("frame")
			if cauchemar != null and cauchemar.visible:
				_ethhd_colorier_cauchemar(case, cauchemar, extension)
			else:
				_ethhd_ajouter_cadre(case, cauchemar, extension)


# Perso gagné en cauchemar : on teinte le cadre du jeu
func _ethhd_colorier_cauchemar(case, cauchemar: Panel, extension) -> void:
	if case.has_meta(ETHHD_META_CAUCHEMAR):
		return
	var cle = extension.id
	if not _ethhd_styles_cauchemar.has(cle):
		# Copie du style posé par le jeu (mêmes marges, même débord de
		# 10 px), avec notre image grise et la couleur de l'extension
		var style = cauchemar.get_stylebox("panel").duplicate()
		style.texture = ETHHD_IMAGE_CAUCHEMAR
		style.modulate_color = extension.color
		_ethhd_styles_cauchemar[cle] = style
	cauchemar.add_stylebox_override("panel", _ethhd_styles_cauchemar[cle])
	case.set_meta(ETHHD_META_CAUCHEMAR, true)


# Autres persos : notre cadre simple, juste sous le nœud du cadre cauchemar
func _ethhd_ajouter_cadre(case, cauchemar, extension) -> void:
	if case.has_node(ETHHD_NOM):
		return
	var cadre = Panel.new()
	cadre.name = ETHHD_NOM
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.anchor_right = 1.0
	cadre.anchor_bottom = 1.0
	cadre.add_stylebox_override("panel", _ethhd_style(extension))
	case.add_child(cadre)
	if cauchemar != null:
		case.move_child(cadre, cauchemar.get_index())


func _ethhd_style(extension) -> StyleBox:
	if not _ethhd_styles.has(extension.id):
		var style = ETHHD_CADRE.duplicate()
		var couleur = extension.color
		style.border_color = Color(couleur.r, couleur.g, couleur.b, ETHHD_CADRE.border_color.a)
		_ethhd_styles[extension.id] = style
	return _ethhd_styles[extension.id]
