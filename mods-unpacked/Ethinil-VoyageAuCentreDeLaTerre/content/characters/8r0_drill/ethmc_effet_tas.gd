extends "res://items/global/effect.gd"

# =============================================================================
#  « Effet » d'un TAS DE FERRAILLE : il ne fait rien en jeu, il sert
#  seulement à écrire la fiche du tas quand on le survole dans l'inventaire.
#
#  La fiche d'un objet (item_description.gd) affiche une ligne par effet, en
#  demandant à chaque effet son texte (get_text). On remplace donc get_text
#  par notre propre texte : les points de la pièce, puis la liste des objets
#  installés dedans. Le texte est du BBCode (RichTextLabel) : [color=#…].
#
#  Unity : c'est comme surcharger ToString() d'une classe pour qu'une UI
#  existante l'affiche.
# =============================================================================

const PIECES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_pieces.gd")

const GRIS = "#9a9a9a"
const VERT = "#5ae65a"

var piece: int = 0


func get_text(player_index: int, _colored: bool = true) -> String:
	var points = PIECES.nombre(player_index, piece)
	var texte = ""
	if points >= PIECES.POINTS_PAR_PIECE:
		texte = "[color=%s]%s[/color]" % [VERT, tr("ETHMC_PIECE_REPAREE")]
		texte += "\n[color=%s]%s[/color]" % [VERT, tr("ETHMC_BONUS_ACTIF").format([PIECES.texte_bonus(piece)])]
	else:
		# Le bonus monte à CHAQUE point (pas seulement une fois la pièce
		# finie) : on montre le bonus déjà gagné, puis ce que rapporte
		# chaque réparation
		texte = tr("ETHMC_PIECE_POINTS").format([points, PIECES.POINTS_PAR_PIECE])
		if points > 0:
			texte += "\n[color=%s]%s[/color]" % [VERT, tr("ETHMC_BONUS_ACTIF").format([PIECES.texte_bonus(piece, points)])]
		texte += "\n[color=%s]%s[/color]" % [GRIS, tr("ETHMC_BONUS_A_VENIR").format([PIECES.texte_bonus(piece, 1)])]

	# Les objets installés, regroupés (« Crayon ×2 (+2) »)
	var comptes = {}
	for id in PIECES.installes(player_index)[piece]:
		comptes[id] = comptes.get(id, 0) + 1
	if comptes.empty():
		texte += "\n[color=%s]%s[/color]" % [GRIS, tr("ETHMC_PIECE_VIDE")]
	for id in comptes:
		if id == PIECES.ID_JOKER:
			var ligne_joker = tr("ETHMC_JOKER_NOM")
			if comptes[id] > 1:
				ligne_joker += " ×%d" % comptes[id]
			texte += "\n" + ligne_joker + " [color=%s](+%d)[/color]" % [GRIS, comptes[id]]
			continue
		var objet = PIECES.objet_par_id(id)
		if objet == null:
			continue
		var ligne = tr(objet.name)
		if comptes[id] > 1:
			ligne += " ×%d" % comptes[id]
		ligne += " [color=%s](+%d)[/color]" % [GRIS, PIECES.points_objet(objet) * comptes[id]]
		texte += "\n" + ligne
	return texte


# Pas d'icône devant la ligne
func get_icon(_player_index: int) -> Texture:
	return null
