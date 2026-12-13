extends Reference

# =============================================================================
#  SUIVI des quêtes (mod Ethinil-Quests) : qui a pris quoi, où il en est.
#  Rangé sur RunData (le singleton de la partie) avec set_meta, une case par
#  joueur : { "quete": my_id, "compte": 0, "faite": false }.
#  Limite connue : une partie quittée puis reprise perd l'avancement (les
#  « meta » ne sont pas dans la sauvegarde) ; la quête elle-même (l'objet)
#  est bien gardée.
# =============================================================================

const META = "ethq_etat"
const META_CHOIX = "ethq_choix"     # pour le « Recommencer » : [my_id ou ""]
const ETHQ_ANNONCE = preload("res://mods-unpacked/Ethinil-Quests/content/ui/ethq_annonce.gd")


static func _table() -> Array:
	if not RunData.has_meta(META):
		RunData.set_meta(META, [{}, {}, {}, {}])
	return RunData.get_meta(META)


static func etat(player_index: int) -> Dictionary:
	if player_index < 0 or player_index > 3:
		return {}
	return _table()[player_index]


static func quete(player_index: int):
	var e = etat(player_index)
	if e.empty():
		return null
	for item in ItemService.items:
		if item.my_id == e.quete:
			return item
	return null


static func objectif(player_index: int):
	var q = quete(player_index)
	if q == null:
		return null
	for effet in q.effects:
		if effet != null and effet.has_method("get_id") and effet.get_id() == "ethq_objectif":
			return effet
	return null


# Donne la quête au joueur (l'objet) et démarre le suivi
static func commencer(quete_data, player_index: int) -> void:
	var t = _table()
	t[player_index] = {"quete": quete_data.my_id, "compte": 0, "faite": false}
	RunData.set_meta(META, t)
	# Une COPIE par joueur : son icône change quand LUI l'accomplit
	RunData.add_item(quete_data.duplicate(), player_index)
	# Les conditions (cachées) : appliquées comme les effets d'un objet
	for c in quete_data.conditions:
		if c != null:
			c._generate_hashes()
			c.apply(player_index)
	RunData._are_player_stats_dirty[player_index] = true
	Utils.reset_stat_cache(player_index)


static func oublier_tout() -> void:
	RunData.set_meta(META, [{}, {}, {}, {}])


# Ajoute à l'avancement (ennemis, arbres) ; accomplit si le compte est atteint
static func avancer(player_index: int, type: int, combien: int, noeud: Node) -> void:
	var e = etat(player_index)
	if e.empty() or e.faite:
		return
	var obj = objectif(player_index)
	if obj == null or obj.objective != type:
		return
	e.compte += combien
	if e.compte >= obj.count:
		accomplir(player_index, noeud)


# Objectif atteint : récompense donnée une fois, message à l'écran
static func accomplir(player_index: int, noeud: Node = null) -> void:
	var e = etat(player_index)
	if e.empty() or e.faite:
		return
	e.faite = true
	var q = quete(player_index)
	if q == null:
		return
	# La copie du joueur dans son inventaire : icône « accomplie »
	for item in RunData.players_data[player_index].items:
		if item.my_id == q.my_id and "ethq_accomplie" in item:
			item.ethq_accomplie = true
	for effet in q.effects:
		if effet != null and effet.has_method("donner"):
			effet.donner(player_index)
	if noeud != null and noeud.is_inside_tree():
		_annoncer(noeud, player_index, q)


# « Quête Chasseur de têtes accomplie ! » : petite fenêtre avec l'icône de
# la quête et sa coche (content/ui/ethq_annonce.gd). En coop : « P2 : … ».
static func _annoncer(noeud: Node, player_index: int, q) -> void:
	var titre = TranslationServer.translate("ETHQ_QUETE_ACCOMPLIE").format([TranslationServer.translate(q.name)])
	if RunData.is_coop_run:
		titre = "P%d : %s" % [player_index + 1, titre]
	var icone = q.get_icon()
	for item in RunData.players_data[player_index].items:
		if item.my_id == q.my_id and "ethq_accomplie" in item:
			icone = item.get_icon()
	ETHQ_ANNONCE.annoncer(noeud, icone, titre, player_index)


# ------------------------------------------- ALLER-RETOUR DANS LES MENUS ---
# Les écrans du jeu (arme, Danger) remettent souvent les patates à zéro
# quand on revient en arrière (RunData.revert_all_selections). Ces outils
# retirent et redonnent les quêtes choisies (META_CHOIX).

# La quête choisie par ce joueur (la vraie, rangée dans le jeu), ou null
static func quete_choisie(player_index: int):
	var choix = RunData.get_meta(META_CHOIX) if RunData.has_meta(META_CHOIX) else []
	if player_index >= choix.size() or choix[player_index] == "":
		return null
	for item in ItemService.items:
		if item.my_id == choix[player_index] and item.has_method("accepte_perso"):
			return item
	return null


# Vrai si CE joueur a une quête qui impose son arme
static func saute_les_armes(player_index: int) -> bool:
	var q = quete_choisie(player_index)
	return q != null and q.skip_weapon_selection


# Vrai si TOUS les joueurs ont une quête qui impose son arme
static func tous_sautent_les_armes() -> bool:
	for p in RunData.get_player_count():
		if not saute_les_armes(p):
			return false
	return RunData.get_player_count() > 0


# Enlève les quêtes (les objets) de l'inventaire de tous les joueurs
static func retirer_les_quetes() -> void:
	for p in RunData.get_player_count():
		for item in RunData.players_data[p].items.duplicate():
			if item.has_method("accepte_perso"):
				RunData.remove_item(item, p)
				for c in item.conditions:
					if c != null:
						c.unapply(p)


# Redonne à chacun la quête qu'il avait choisie (avancement à zéro)
static func redonner_les_quetes() -> void:
	oublier_tout()
	for p in RunData.get_player_count():
		var q = quete_choisie(p)
		if q != null:
			commencer(q, p)
