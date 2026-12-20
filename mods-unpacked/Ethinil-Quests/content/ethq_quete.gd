extends "res://items/global/item_data.gd"

# =============================================================================
#  UNE QUÊTE (mod Ethinil-Quests). C'est un OBJET du jeu (ItemData) :
#   - nom, icône, effets : comme n'importe quel objet (fiche lisible au
#     survol, gardé par la sauvegarde) ;
#   - ses effets sont des TEXTES : la citation (ethq_effet_texte.gd),
#     l'objectif (ethq_effet_objectif.gd) et la récompense
#     (ethq_effet_recompense.gd). Rien n'est donné en la prenant : la
#     récompense arrive quand l'objectif est atteint.
#
#  Réglages en plus (Inspecteur) :
#   - Excluded Characters : ids des persos qui ne peuvent pas la prendre
#     (ex. "character_ethbk_berserker") ;
#   - Owner Characters : ids des persos pour qui la quête est prévue
#     (carte en tête de liste, icône, « Quête prévue pour » dans la fiche) ;
#   - Required Weapon : l'arme que la quête exige (mêlée, distance…). Les
#     persos qui ne peuvent pas en porter sont exclus tout seuls ;
#   - Skip Weapon Selection : la quête impose son arme, on saute le choix
#     de l'arme ;
#   - Epic : quête « épique » (cadre doré, ligne d'avertissement).
#
#   - Conditions : effets appliqués dès que la quête est prise, cachés
#     (voir plus bas) ;
#   - Completed Icon : l'icône quand la quête est accomplie. Vide = l'icône
#     de la quête avec une petite coche verte en bas à droite, dessinée
#     par le script (rien à préparer pour une nouvelle quête).
#
#  À régler aussi sur l'objet : Can Be Looted DÉCOCHÉ (jamais en boutique ni
#  en caisse), Unlocked By Default coché, Max Nb = 1.
#
#  Unity : un ScriptableObject « Quest » qui hérite de « Item ».
# =============================================================================

export(Array, String) var excluded_characters = []
# Persos pour qui la quête est PRÉVUE (sa « quête personnelle ») : leur
# icône sur la carte, la carte placée juste après « Aucune quête » et
# « ? », et « Quête prévue pour : » + leurs têtes dans la fiche.
export(Array, String) var owner_characters = []
# ARME EXIGÉE : les persos qui ne peuvent pas porter ce genre d'arme sont
# exclus tout seuls (sans les écrire dans Excluded Characters).
# Menu déroulant dans l'Inspecteur. Unity : un enum public.
const ARME_AUCUNE = 0
const ARME_MELEE = 1
const ARME_DISTANCE = 2
const ARME_QUELCONQUE = 3
# Effect.StorageMethod.REPLACE du jeu (SUM = 0, KEY_VALUE = 1, REPLACE = 2)
const STOCKAGE_REMPLACE = 2
# Libellés en anglais pour les moddeurs (seul le texte du menu change :
# les valeurs 0 à 3 restent les mêmes, les quêtes existantes ne bougent pas).
export(int, "None", "Melee weapon", "Ranged weapon", "Any weapon") var required_weapon = 0
export(bool) var skip_weapon_selection = false
# QUÊTE ÉPIQUE : elle change vraiment la façon de jouer le perso (ex. la
# hache-démon). Sur l'écran du choix : cadre doré animé autour de l'icône ;
# dans la fiche : la ligne « ! Cette quête modifie fortement… », ajoutée
# toute seule par ETHQ.ajouter_quete().
export(bool) var epic = false
export(Texture) var completed_icon = null
# CONDITIONS : des effets ordinaires du jeu, appliqués dès que la quête est
# prise, mais PAS affichés dans la fiche (ex. une arme de départ maudite,
# un malus). La fiche (« Effects ») reste courte et mystérieuse ; les
# conditions font le travail. Retirées si le joueur revient en arrière.
export(Array, Resource) var conditions = []

const ETHQ_OBJECTIF = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_effet_objectif.gd")
const ETHQ_COCHE = preload("res://mods-unpacked/Ethinil-Quests/content/icones/ethq_coche.png")

# Chaque joueur reçoit SA copie de la quête (ethq_suivi.gd, commencer) :
# en coop, l'un peut l'avoir accomplie et pas l'autre.
var ethq_accomplie = false
var _ethq_icone_cochee = null


# Le jeu demande l'icône d'un objet ici (cases d'inventaire, fiche)
func get_icon() -> Resource:
	if not ethq_accomplie:
		return .get_icon()
	if completed_icon != null:
		return completed_icon
	if _ethq_icone_cochee == null:
		_ethq_icone_cochee = _ethq_dessiner_coche(.get_icon())
	return _ethq_icone_cochee


# Copie l'image de l'icône et colle la coche dessus, en bas à droite.
# Unity : comme lire puis écrire les pixels d'une Texture2D.
func _ethq_dessiner_coche(icone: Texture) -> Texture:
	if icone == null:
		return ETHQ_COCHE
	var image: Image = icone.get_data()
	var coche: Image = ETHQ_COCHE.get_data()
	if image == null or coche == null:
		return icone
	image = image.duplicate()
	coche = coche.duplicate()
	if image.is_compressed():
		image.decompress()
	if coche.is_compressed():
		coche.decompress()
	image.convert(Image.FORMAT_RGBA8)
	coche.convert(Image.FORMAT_RGBA8)
	# La coche fait la moitié de l'icône
	var cote = int(image.get_width() * 0.5)
	coche.resize(cote, int(cote * coche.get_height() / float(coche.get_width())), Image.INTERPOLATE_BILINEAR)
	var position = Vector2(image.get_width() - coche.get_width(), image.get_height() - coche.get_height())
	image.blend_rect(coche, Rect2(Vector2.ZERO, coche.get_size()), position)
	var texture = ImageTexture.new()
	texture.create_from_image(image)
	return texture


# Ce perso a-t-il le droit de prendre cette quête ?
# (Excluded Characters, puis Required Weapon)
func accepte_perso(perso) -> bool:
	if perso == null:
		return true
	# Sa quête personnelle : toujours permise
	if owner_characters.has(perso.my_id):
		return true
	if excluded_characters.has(perso.my_id):
		return false
	if _ethq_jamais_meca(perso):
		return false
	return not _ethq_arme_interdite(perso)


# OBJECTIF « ennemis mécas » : un perso « mutant uniquement » (le Variant,
# effet du jeu « mutant_only ») ne fera jamais apparaître d'ennemis mécas
# (global/team_evolution.gd : il faut une Évolution POSITIVE). Exclu tout
# seul, comme pour Required Weapon ; les persos des autres mods aussi,
# s'ils utilisent cet effet du jeu.
func _ethq_jamais_meca(perso) -> bool:
	var meca_exige = false
	for e in effects:
		if e != null and e.has_method("get_id") and e.get_id() == "ethq_objectif" and e.objective == ETHQ_OBJECTIF.Objective.KILL_MECA_ENEMIES:
			meca_exige = true
	if not meca_exige:
		return false
	for e in perso.effects:
		if e != null and e.key == "mutant_only" and e.value > 0:
			return true
	return false


# REQUIRED WEAPON : on lit les effets de la fiche du perso, comme le jeu.
# Ça marche aussi pour les persos des autres mods, s'ils utilisent ces
# effets du jeu de base :
#   - « no_melee_weapons » / « no_ranged_weapons » à 1 ;
#   - « weapon_slot » REMPLACÉ par 0 (Taureau, Dompteur : aucune arme).
#     Le Manchot a aussi « weapon_slot », mais il l'ADDITIONNE (-5) : il
#     garde une arme, il n'est pas concerné.
func _ethq_arme_interdite(perso) -> bool:
	if required_weapon == ARME_AUCUNE:
		return false
	for e in perso.effects:
		if e == null:
			continue
		if e.key == "weapon_slot" and e.storage_method == STOCKAGE_REMPLACE and e.value <= 0:
			return true
		if required_weapon == ARME_MELEE and e.key == "no_melee_weapons" and e.value > 0:
			return true
		if required_weapon == ARME_DISTANCE and e.key == "no_ranged_weapons" and e.value > 0:
			return true
	return false
