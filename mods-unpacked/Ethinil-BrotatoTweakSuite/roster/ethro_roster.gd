extends Reference

# =============================================================================
#  Module Roster (préfixe ethro_) : outils communs.
#
#  - VANILLA : la fausse extension « Brotato Vanilla » (une UpdateData comme
#    celles du jeu, réglable dans l'Inspecteur : vanilla/ethro_vanilla_update.tres).
#    Elle n'est PAS ajoutée à ItemService.update_data_list : sinon les objets
#    du jeu de base seraient comptés deux fois dans la boutique. Elle sert
#    seulement à cacher / griser les persos du jeu de base.
#  - Son état coché / décoché est rangé par le jeu lui-même, comme pour les
#    vraies extensions (ProgressData.deactivated_update_data, id
#    « ethro_vanilla ») : le jeu ne s'en sert que pour les ids de sa liste,
#    donc ça ne change rien à la boutique.
#  - Le réglage « masquer » (la case du panneau d'options) est rangé par BTS
#    dans user://ethinil_bts.cfg (dossier AppData\Roaming\Brotato).
#
#  Fonctions « static » : on les appelle sans créer d'objet, via la constante
#  ETHRO = preload(".../ethro_roster.gd") dans les extensions.
# =============================================================================

const VANILLA = preload("res://mods-unpacked/Ethinil-BrotatoTweakSuite/roster/vanilla/ethro_vanilla_update.tres")

const FICHIER = "user://ethinil_bts.cfg"
const SECTION = "roster"
const CLE_MASQUER = "masquer_desactives"
# Valeur de la case la toute première fois (avant que le joueur y touche)
const MASQUER_PAR_DEFAUT = false
# Copie en mémoire du réglage, pour ne pas relire le fichier à chaque case
const META_MASQUER = "ethro_masquer"


# La case « masquer » est-elle cochée ?
static func masquer_actif() -> bool:
	if not Engine.has_meta(META_MASQUER):
		var valeur = MASQUER_PAR_DEFAUT
		var cfg = ConfigFile.new()
		if cfg.load(FICHIER) == OK:
			valeur = bool(cfg.get_value(SECTION, CLE_MASQUER, MASQUER_PAR_DEFAUT))
		Engine.set_meta(META_MASQUER, valeur)
	return Engine.get_meta(META_MASQUER)


static func regler_masquer(valeur: bool) -> void:
	Engine.set_meta(META_MASQUER, valeur)
	var cfg = ConfigFile.new()
	var _e = cfg.load(FICHIER)  # garde les autres réglages BTS déjà rangés
	cfg.set_value(SECTION, CLE_MASQUER, valeur)
	_e = cfg.save(FICHIER)


# L'extension qui CONTIENT ce perso (celle dont item_set.characters le
# liste) ; sinon VANILLA si c'est un perso du jeu de base ; sinon null (perso
# d'un mod qui n'a pas d'extension : ni Vanilla, ni rien d'autre).
# On compare les my_id : l'écran du perso travaille sur des COPIES des fiches
# (duplicate()), qui n'ont plus de chemin de fichier.
static func extension_du_perso(perso):
	for update in ItemService.update_data_list:
		if update == null or update.item_set == null:
			continue
		for fiche in update.item_set.characters:
			if fiche != null and fiche.my_id == perso.my_id:
				return update
	if est_du_jeu_de_base(perso):
		return VANILLA
	return null


# Vrai seulement pour les persos d'origine du jeu. Certains mods rangent leurs
# persos dans la liste du jeu de base (base_game_item_set) : on les reconnaît
# au chemin de leur fiche, qui commence par res://mods-unpacked/.
static func est_du_jeu_de_base(perso) -> bool:
	var base = ItemService.base_game_item_set
	if base == null:
		return false
	for fiche in base.characters:
		if fiche != null and fiche.my_id == perso.my_id:
			return not fiche.resource_path.begins_with("res://mods-unpacked/")
	return false


# Renvoie l'extension coupée qui doit faire disparaître (ou griser) ce perso,
# ou null. La règle du jeu (« required_item_set ») est déjà vérifiée avant.
#  - Vanilla décoché → les persos du jeu de base, toujours.
#  - avec_contenant (case « masquer » cochée) → aussi l'extension qui le
#    CONTIENT (règle B du 17/12 : couper VACDLT fait disparaître ses persos).
static func extension_coupee(perso, avec_contenant: bool):
	var extension = extension_du_perso(perso)
	if extension == null:
		return null
	if extension == VANILLA:
		return null if ProgressData.is_update_data_selected(VANILLA.id) else VANILLA
	if avec_contenant and not ProgressData.has_item_set(extension.id):
		return extension
	return null
