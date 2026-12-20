extends Reference

# =============================================================================
#  ETHINIL-QUESTS : CE QU'UN AUTRE MOD PEUT APPELER (l'« API » du mod).
#  Tout est « static » : on n'a rien à créer, on appelle directement.
#
#      const ETHQ = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")
#
#      # dans le _ready de son mod_main.gd :
#      ETHQ.ajouter_quete("res://mods-unpacked/MonMod/quetes/ma_quete.tres")
#
#      # objectif « Custom » : quand le joueur réussit, ailleurs dans son mod
#      ETHQ.accomplir(player_index, un_noeud_de_la_scene)
#
#  Voir LISEZMOI.md pour créer une quête pas à pas.
#  Unity : une classe statique publique (static class QuestsAPI).
# =============================================================================

const ETHQ_SUIVI = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_suivi.gd")
const ETHQ_INDISPO = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_effet_indispo.gd")
const ETHQ_PS = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_effet_ps.gd")
const ETHQ_PROPRIETAIRE = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_effet_proprietaire.gd")
const ETHQ_EPIQUE = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_effet_epique.gd")


# Ajoute une quête au jeu (un chemin vers son .tres, ou la ressource déjà
# chargée). Elle est rangée avec les objets du jeu de base (en mémoire
# seulement), « Can Be Looted » décoché : jamais en boutique ni en caisse.
# L'écran du choix de la quête la trouvera tout seul.
# Rend la quête (ou null si le fichier est introuvable).
static func ajouter_quete(quete):
	if quete is String:
		if not ResourceLoader.exists(quete):
			ModLoaderLog.warning("Quête introuvable : " + quete, "Ethinil-Quests")
			return null
		quete = load(quete)
	if quete == null or not quete.has_method("accepte_perso"):
		ModLoaderLog.warning("Ce n'est pas une quête (script ethq_quete.gd) : " + str(quete), "Ethinil-Quests")
		return null
	# Lignes ajoutées toutes seules en bas de la fiche (rien à faire dans
	# l'Inspecteur) :
	#  - « Quête prévue pour : » + les têtes des persos (Owner Characters) ;
	#  - « Le personnage a été adapté… » (en gris, en haut) quand une
	#    condition a dû adapter le perso du joueur (ex. ethq_effet_arme_imposee.gd).
	# Les persos exclus n'ont pas de liste : leur carte grisée suffit.
	# Et TOUT EN HAUT : « Cette quête n'est pas disponible pour ce
	# personnage. » (en rouge, seulement pour un perso qui ne peut pas)
	if not _a_la_ligne(quete, "ethq_indispo"):
		var ligne_indispo = ETHQ_INDISPO.new()
		ligne_indispo.quete_ref = weakref(quete)
		quete.effects.insert(0, ligne_indispo)
	if not quete.owner_characters.empty() and not _a_la_ligne(quete, "ethq_proprietaire"):
		var ligne_proprio = ETHQ_PROPRIETAIRE.new()
		ligne_proprio.ids = quete.owner_characters.duplicate()
		quete.effects.append(ligne_proprio)
	var adapte = false
	for c in quete.conditions:
		if c != null and c.has_method("adapte_perso"):
			adapte = true
	if adapte and not _a_la_ligne(quete, "ethq_ps"):
		var ligne_ps = ETHQ_PS.new()
		ligne_ps.quete_ref = weakref(quete)
		# En haut aussi, juste après la ligne rouge (les deux ne s'affichent
		# jamais ensemble : l'une pour un perso exclu, l'autre pour un perso
		# admis mais adapté)
		quete.effects.insert(1, ligne_ps)
	# Quête ÉPIQUE (case « Epic ») : « ! Cette quête modifie fortement… »
	# en doré, en haut, juste après les lignes rouge / grise ci-dessus
	if quete.epic and not _a_la_ligne(quete, "ethq_epique"):
		var place = 0
		while place < quete.effects.size() and quete.effects[place] != null and quete.effects[place].has_method("get_id") and quete.effects[place].get_id() in ["ethq_indispo", "ethq_ps"]:
			place += 1
		quete.effects.insert(place, ETHQ_EPIQUE.new())
	var base_objets = ItemService.base_game_item_set.items
	if not base_objets.has(quete):
		base_objets.append(quete)
	quete._generate_hashes()
	if not ProgressData.items_unlocked.has(quete.my_id_hash):
		ProgressData.items_unlocked.push_back(quete.my_id_hash)
	ItemService.invalidate_items_cache()
	return quete


# Cette quête a-t-elle déjà cette ligne automatique (son get_id) ?
static func _a_la_ligne(quete, id: String) -> bool:
	for e in quete.effects:
		if e != null and e.has_method("get_id") and e.get_id() == id:
			return true
	return false


# Objectif « Custom » atteint : la récompense est donnée, l'annonce s'affiche.
# « noeud » : n'importe quel nœud de la scène en cours (pour l'annonce).
static func accomplir(player_index: int, noeud: Node = null) -> void:
	ETHQ_SUIVI.accomplir(player_index, noeud)


# Ce joueur a-t-il pris cette quête (son « My Id ») ?
static func a_la_quete(player_index: int, my_id: String) -> bool:
	var e = ETHQ_SUIVI.etat(player_index)
	return not e.empty() and e.quete == my_id


# Cette quête est-elle accomplie pour ce joueur ?
static func est_accomplie(player_index: int) -> bool:
	var e = ETHQ_SUIVI.etat(player_index)
	return not e.empty() and e.faite
