extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « YEUX ROUGES » : seulement pour un Berserker qui porte la hache.
#  Au début de l'interlude (installer), ses yeux rouges (l'apparence
#  ethbk_yeux.png) sont assombris : Dark Eyes. Quand l'étape arrive, ils
#  redeviennent rouges en Seconds secondes. Passée : rouges d'un coup.
#  On ne change pas d'image : on règle modulate (multiplie les couleurs).
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Berserker/content/intro/ethbk_etape_yeux_noeud.gd")
const ETHBK_COMMUN_YEUX = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
const ETHBK_EVOLUTION_YEUX = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const IMAGE_YEUX = "ethbk_yeux.png"

export(Color) var dark_eyes = Color(0.08, 0.08, 0.08)
export(float, 0.0, 5.0) var seconds = 0.6


# Les images des yeux des Berserker de la scène qui portent la hache-démon
static func yeux(main) -> Array:
	var liste = []
	for joueur in main._players:
		if not is_instance_valid(joueur) or not ETHBK_COMMUN_YEUX.est_berserker(joueur.player_index):
			continue
		if ETHBK_EVOLUTION_YEUX.hache(joueur.player_index) == null:
			continue
		for image in joueur._item_appearances:
			if is_instance_valid(image) and image.texture != null and image.texture.resource_path.ends_with(IMAGE_YEUX):
				liste.append(image)
	return liste


func installer(lecteur) -> void:
	for image in yeux(lecteur._main):
		image.modulate = dark_eyes


func sauter(lecteur) -> void:
	for image in yeux(lecteur._main):
		image.modulate = Color.white


func creer_noeud() -> Node:
	return NOEUD.new()
