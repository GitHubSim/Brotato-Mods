extends "res://ui/menus/shop/synergy_container.gd"

# =============================================================================
#  Extension du panneau des classes (celui qui s'affiche à côté d'une arme
#  qu'on survole, dans la boutique et dans le menu pause).
#
#  Le jeu a dessiné 3 cases de classe dans la scène synergy_container.tscn,
#  une par classe, avec TOUS les paliers de bonus (2, 3, 4, 5, 6 armes).
#  Une arme qui a 4 classes ou plus (une arme fusionnée, une super-arme…)
#  faisait planter le jeu au survol (« Invalid get index '3' »), et des
#  cases en plus sortiraient de l'écran.
#
#  Pour ces armes-là (plus de 3 classes), on remplace les cases par UN seul
#  tableau compact, une ligne par classe, avec seulement le bonus ACTIF :
#      Lame (4) : +X % vitesse d'attaque
#      Primitif (2) : +Y PV max
#  Les classes sans bonus actif (moins de 2 armes) sont listées en gris à la
#  fin, ETHCC_SANS_BONUS_PAR_LIGNE par ligne (pour ne pas faire une seule
#  ligne interminable, surtout sur écran large). Une arme de 3 classes ou
#  moins s'affiche comme dans le jeu.
#
#  set_synergies_text est une fonction ordinaire : on appelle bien la version
#  du jeu avec le point.
#
#  Module « Compact Classes » de Brotato Tweak Suite (préfixe ethcc_) : utile à tout mod qui crée
#  des armes de plus de 3 classes (d'abord écrit pour la bibliothèque
#  Transformations, dont les armes fusionnées en ont souvent plus).
# =============================================================================

const ETHCC_CASES_DU_JEU = 3
const ETHCC_TITRE = {"fr": "Classes", "en": "Classes"}
const ETHCC_SANS_BONUS = {"fr": "Sans bonus : ", "en": "No bonus: "}
# Nombre de classes sans bonus par ligne
const ETHCC_SANS_BONUS_PAR_LIGNE = 3

var _ethcc_tableau = null   # notre case compacte (créée au 1er besoin)

# Les autres mods peuvent DEMANDER le tableau compact pour certaines armes,
# même de 3 classes ou moins (plus lisible qu'avec tous les paliers) :
#     Engine.set_meta("ethcc_armes_compactes", ["weapon_mon_arme", ...])
# (on ajoute à la liste si elle existe déjà ; voir LISEZMOI.md)
const ETHCC_META_ARMES = "ethcc_armes_compactes"


static func ethcc_compacte(item_data) -> bool:
	if not (item_data is WeaponData):
		return false
	if item_data.sets.size() > ETHCC_CASES_DU_JEU:
		return true
	return (Engine.has_meta(ETHCC_META_ARMES)
		and Engine.get_meta(ETHCC_META_ARMES).has(item_data.weapon_id))


func set_synergies_text(item_data: ItemParentData, player_index: int) -> void:
	if _ethcc_tableau != null:
		_ethcc_tableau.hide()

	if not ethcc_compacte(item_data):
		.set_synergies_text(item_data, player_index)
		return

	# Le jeu cache ses 3 cases et gère l'affichage : on lui prête une liste
	# de classes VIDE le temps de son travail, puis on remet la vraie.
	var toutes = item_data.sets
	item_data.sets = []
	.set_synergies_text(item_data, player_index)
	item_data.sets = toutes

	_ethcc_afficher_tableau(toutes, player_index)


func _ethcc_afficher_tableau(classes: Array, player_index: int) -> void:
	if _ethcc_tableau == null:
		# duplicate() : copie de la 1re case du jeu, avec ses enfants et son
		# script (même cadre, mêmes polices)
		_ethcc_tableau = synergy_panels[0].duplicate()
		add_child(_ethcc_tableau)

	var langue = TranslationServer.get_locale().substr(0, 2)
	var actives = RunData.players_data[player_index].active_sets
	var lignes = []        # avec couleurs (BBCode)
	var lignes_brutes = [] # sans couleurs (pour calculer la largeur)
	var sans_bonus = []

	for c in classes:
		var nb = actives[c.my_id_hash] if actives.has(c.my_id_hash) else 0
		var nom = tr(c.name) + " (" + str(nb) + ")"
		# Même calcul que le jeu (synergy_panel.gd) : le palier actif est
		# celui de « nb » armes, sans dépasser le dernier palier
		var palier = min(c.set_bonuses.size() + 1, nb) as int
		if palier < 2:
			sans_bonus.append(nom)
			continue
		var bonus = c.set_bonuses[palier - 2]
		var texte = ""
		var brut = ""
		for j in bonus.size():
			texte += bonus[j].get_text(player_index, true)
			brut += bonus[j].get_text(player_index, false)
			if j < bonus.size() - 1:
				texte += ", "
				brut += ", "
		lignes.append(nom + " : " + texte)
		lignes_brutes.append(nom + " : " + brut)

	if not sans_bonus.empty():
		# Par paquets de ETHCC_SANS_BONUS_PAR_LIGNE : « Sans bonus : A, B, C »
		# puis les suivantes en dessous, décalées pour rester alignées
		var titre = ETHCC_SANS_BONUS.get(langue, ETHCC_SANS_BONUS.en)
		var retrait = "    "
		var i = 0
		while i < sans_bonus.size():
			# slice(début, fin) : en Godot 3, « fin » est INCLUSE
			var paquet = sans_bonus.slice(i, int(min(i + ETHCC_SANS_BONUS_PAR_LIGNE, sans_bonus.size())) - 1)
			var debut = titre if i == 0 else retrait
			var fin = "," if i + ETHCC_SANS_BONUS_PAR_LIGNE < sans_bonus.size() else ""
			var ligne = debut + _ethcc_joindre(paquet, ", ") + fin
			lignes.append("[color=" + Utils.GRAY_COLOR_STR + "]" + ligne + "[/color]")
			lignes_brutes.append(ligne)
			i += ETHCC_SANS_BONUS_PAR_LIGNE

	_ethcc_tableau._synergy_name.text = ETHCC_TITRE.get(langue, ETHCC_TITRE.en)
	_ethcc_tableau._synergy_effects.bbcode_text = _ethcc_joindre(lignes, "\n")
	_ethcc_tableau._plain_text = _ethcc_joindre(lignes_brutes, "\n")
	_ethcc_tableau._resize_to_text()
	_ethcc_tableau.show()


static func _ethcc_joindre(liste: Array, separateur: String) -> String:
	var texte = ""
	for i in liste.size():
		texte += liste[i]
		if i < liste.size() - 1:
			texte += separateur
	return texte
