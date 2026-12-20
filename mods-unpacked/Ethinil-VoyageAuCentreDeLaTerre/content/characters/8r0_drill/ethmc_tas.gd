extends Reference

# =============================================================================
#  Les 6 TAS DE FERRAILLE de l'inventaire (un par pièce du mecha).
#
#  Un objet INSTALLÉ ne s'affiche plus dans la liste normale des objets :
#  il « rejoint » le tas de sa pièce. La liste normale ne montre donc que les
#  objets achetés normalement : on ne confond plus « Crayon acheté » et
#  « Crayon installé ».
#
#  ATTENTION : seul l'AFFICHAGE change. Pour le jeu, les objets installés
#  sont toujours dans l'inventaire (RunData) et leurs effets marchent.
#
#  Un tas est un faux objet (ItemData créé en code, jamais donné au joueur) :
#   - icône = le dessin du tas (tas/ethmc_tas_<pièce>.png) ;
#   - nom = la pièce (« Blindage ») ;
#   - rang (couleur du cadre) selon l'avancement : gris, bleu, violet, et
#     rouge quand la pièce est réparée ;
#   - fiche = points + objets installés (ethmc_effet_tas.gd).
#  Un clic sur un tas, en boutique, ouvre la fenêtre du mecha (shop.gd).
# =============================================================================

const PIECES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")
const EFFET_TAS = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_effet_tas.gd")
const IMAGES = "res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/tas/ethmc_tas_%s_icone.png"

# Début de l'identifiant des tas (« ethmc_tas_blindage »…) : sert à les
# reconnaître (clic dans l'inventaire)
const PREFIXE_ID = "ethmc_tas_"


static func est_un_tas(objet) -> bool:
	return objet != null and objet is ItemData and objet.my_id.begins_with(PREFIXE_ID)


static func piece_du_tas(objet) -> int:
	return PIECES.PIECES.find(objet.my_id.trim_prefix(PREFIXE_ID))


# Rang (couleur du cadre) selon les points : 0-2 gris, 3-5 bleu, 6-7 violet,
# réparée = rouge
static func _rang(points: int) -> int:
	if points >= PIECES.POINTS_PAR_PIECE:
		return ItemParentData.Tier.LEGENDARY
	if points >= 6:
		return ItemParentData.Tier.RARE
	if points >= 3:
		return ItemParentData.Tier.UNCOMMON
	return ItemParentData.Tier.COMMON


static func creer_tas(player_index: int, piece: int) -> ItemData:
	var tas = ItemData.new()
	tas.my_id = PREFIXE_ID + PIECES.PIECES[piece]
	# Le « hash » sert à regrouper les objets identiques (« ×2 ») : il faut
	# le calculer tout de suite, sinon les 6 tas auraient le même (vide) et
	# seraient regroupés en un seul « tas ×6 »
	tas.my_id_hash = Keys.generate_hash(tas.my_id)
	tas.name = PIECES.NOMS[piece]
	tas.icon = load(IMAGES % PIECES.PIECES[piece])
	tas.tier = _rang(PIECES.nombre(player_index, piece))
	tas.can_be_looted = false
	tas.unlocked_by_default = true
	tas.is_lockable = false
	# Pas de « fiche cachée » du Codex (le jeu cache la description d'un
	# objet jamais acheté dans certains écrans)
	tas.unlock_codex_descr_after_get_it = 0
	tas.tracking_text = "[EMPTY]"
	var effet = EFFET_TAS.new()
	effet.piece = piece
	tas.effects = [effet]
	return tas


# La liste à AFFICHER : les objets du joueur, moins les objets installés,
# plus les 6 tas (juste après le perso)
static func liste_affichee(player_index: int, objets: Array) -> Array:
	# Combien d'exemplaires de chaque objet sont installés
	var a_retirer = {}
	for liste in PIECES.installes(player_index):
		for id in liste:
			a_retirer[id] = a_retirer.get(id, 0) + 1

	var resultat = []
	for objet in objets:
		if objet is ItemData and a_retirer.get(objet.my_id, 0) > 0:
			a_retirer[objet.my_id] -= 1
			continue
		resultat.append(objet)

	# Les tas, après le perso s'il est en tête de liste
	var position = 1 if resultat.size() > 0 and resultat[0] is CharacterData else 0
	for piece in PIECES.PIECES.size():
		resultat.insert(position + piece, creer_tas(player_index, piece))
	return resultat
