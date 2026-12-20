extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape_jouable.gd"

# =============================================================================
#  ÉTAPE « TOUCHER » : s'approcher de tous les objets de la liste. Pour
#  ramasser des choses, ou simplement « allez jusque-là » (un seul objet).
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_toucher_noeud.gd")
const OBJET = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_objet_noeud.gd")

# Les objets (ressources avec le script ethin_objet.gd)
export(Array, Resource) var objects = []
# Coché : aussi ce qu'un boss a lâché juste avant (« Dropped Object »)
export(bool) var include_dropped = false
# Coché : ils disparaissent quand on les touche (ramassés)
export(bool) var pick_up = true
# Coché : le joueur qui les ramasse les brandit au-dessus de sa tête, jusqu'à
# la fin de l'interlude
export(bool) var hold_up = false
export(AudioStream) var touch_sound = null


func installer(lecteur) -> void:
	for objet in objects:
		var noeud = OBJET.new()
		noeud.hauteur = objet.height
		noeud.rayon = objet.radius
		noeud.arme = objet.weapon_id
		noeud.montrer(objet.image)
		if objet.cursed:
			noeud.maudire(objet.curse_point)
		if objet.outline_color.a > 0.0:
			noeud.contourner(objet.outline_color)
		if objet.pulse_seconds > 0.0:
			noeud.pulser(objet.pulse_seconds, objet.pulse_color)
		lecteur.poser(self, noeud, objet.map_point)


# Passée (appui long) : les objets à ramasser disparaissent tout de suite,
# comme s'ils avaient été pris. Sans ça, ils restaient au sol jusqu'au
# fondu de la fin. (Les objets qu'on touche sans les prendre restent.)
func sauter(lecteur) -> void:
	if not pick_up:
		return
	for noeud in lecteur.objets_de(self):
		# Déjà ramassé : supprimé
		if is_instance_valid(noeud):
			# hide() : invisible DÈS CETTE IMAGE. Le rangement de la fin
			# (ranger_les_objets) peut arriver dans la même image et relancer
			# un fondu de 0,5 s : caché, on ne le voit pas.
			noeud.hide()
			noeud.partir(0.01)


func creer_noeud() -> Node:
	return NOEUD.new()
