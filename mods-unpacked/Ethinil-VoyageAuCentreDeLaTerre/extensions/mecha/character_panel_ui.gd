extends "res://ui/menus/ingame/character_panel_ui.gd"

# =============================================================================
#  Grand panneau du personnage (écran de sélection du perso et de l'arme) :
#  pour le PILOTE qui a pris la quête 8R0-DR1LL, on montre la GRANDE IMAGE
#  (le pilote devant son épave) au lieu de la patate dessinée en direct.
#  17/12 : le Pilote est un perso « normal » ; sur l'écran du choix du perso
#  (et du choix de la quête, avant de l'accepter) on voit sa patate comme
#  les autres. L'épave n'arrive qu'une fois la quête acceptée.
#
#  Le jeu dessine la patate avec des nœuds 2D (« CharacterAnimation ») posés
#  sur un petit sol (« TileMap »). On garde le sol et son cadre, on cache la
#  patate, et on pose notre image par-dessus. Le panneau sert pour TOUS les
#  persos (il change quand on survole un autre perso) : il faut donc tout
#  remettre comme avant quand ce n'est pas le nôtre.
#
#  COOP : le jeu passe le panneau en mise en page ÉTROITE (_small(true) :
#  une seule colonne, case du perso d'environ 130 px de haut, patate en
#  petit). La grande image n'y tient pas : elle recouvrait le nom. Dans ce
#  cas, on garde la patate du jeu (le pilote avec son casque), comme les
#  autres persos.
# =============================================================================

const ETHMC_QUETES = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")
# La quête qui fait venir l'épave
const ETHMC_QUETE_MECHA = "item_ethmc_quete_mecha"

# Id du perso -> image à afficher (on pourra en ajouter d'autres)
const ETHMC_PORTRAITS = {
	"character_ethmc_8r0_drill": "res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_portrait.png",
}
# Place de l'image dans le cadre (repère du nœud CharacterVisual : le cadre
# va de x = -110 à 118 et de y = -129 à 121, on laisse une petite marge)
const ETHMC_POSITION = Vector2(-102, -121)
const ETHMC_TAILLE = Vector2(212, 234)

var _ethmc_portrait: TextureRect = null
# Le perso affiché (pour refaire l'affichage quand la mise en page change)
var _ethmc_donnees = null
var _ethmc_joueur = 0


func set_data(p_item_data: ItemParentData, _player_index: int) -> void:
	# D'abord le panneau normal du jeu, puis notre retouche
	.set_data(p_item_data, _player_index)
	_ethmc_joueur = _player_index
	_ethmc_maj_portrait(p_item_data)


func _show_random():
	._show_random()
	_ethmc_maj_portrait(null)


# Le jeu change de mise en page (large en solo, étroite en coop) : il peut
# le faire avant ou après set_data, on refait donc notre affichage ici aussi
func _small(small):
	._small(small)
	_ethmc_maj_portrait(_ethmc_donnees)


func _ethmc_maj_portrait(donnees) -> void:
	_ethmc_donnees = donnees
	# (le jeu peut appeler _small avant que le panneau soit prêt)
	if _character_infos_container == null or _characterAnimation == null:
		return
	var chemin = ""
	# Mise en page étroite (coop) : une seule colonne. Pas de grande image.
	var etroit = _character_infos_container.columns == 1
	if donnees != null and ETHMC_PORTRAITS.has(donnees.my_id) and not etroit and _ethmc_quete_prise():
		chemin = ETHMC_PORTRAITS[donnees.my_id]

	# Pas notre perso : on remet la patate du jeu
	if chemin == "":
		if _ethmc_portrait != null:
			_ethmc_portrait.visible = false
		_characterAnimation.visible = true
		return

	# Notre perso : on crée l'image la première fois, puis on la réutilise
	if _ethmc_portrait == null:
		_ethmc_portrait = TextureRect.new()
		_ethmc_portrait.expand = true
		# Garde les proportions de l'image et la centre dans le cadre
		_ethmc_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_ethmc_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ethmc_portrait.rect_position = ETHMC_POSITION
		_ethmc_portrait.rect_size = ETHMC_TAILLE
		_chara_visual.add_child(_ethmc_portrait)
	_ethmc_portrait.texture = load(chemin)
	_ethmc_portrait.visible = true
	_characterAnimation.visible = false


# Ce joueur a-t-il ACCEPTÉ la quête 8R0-DR1LL ? Jamais sur l'écran du choix
# du perso : si on y revient avec « Retour », la quête de la partie
# précédente est peut-être encore notée (elle n'est retirée qu'en
# rouvrant l'écran des quêtes).
func _ethmc_quete_prise() -> bool:
	var scene = get_tree().current_scene if is_inside_tree() else null
	if scene != null and scene.filename == MenuData.character_selection_scene:
		return false
	return ETHMC_QUETES.a_la_quete(_ethmc_joueur, ETHMC_QUETE_MECHA)



# =============================================================================
#  La radiocommande du Pilote, dans ce panneau aussi : visible seulement si
#  la liste affichée contient au moins un Sparky. Sur l'écran de choix du
#  perso, il n'y a pas encore d'arme : elle n'apparaît donc pas.
#  apply_objects_display reçoit les armes ET les objets ; il ne passe que
#  les objets à apply_items_appearance. On note donc s'il y a un drone avant.
# =============================================================================

var _ethmc_avec_drone = false


func apply_objects_display(all_objects: Array, character: ItemParentData) -> void:
	_ethmc_avec_drone = false
	for objet in all_objects:
		if objet is WeaponData and objet.weapon_id == "weapon_ethmc_drone":
			_ethmc_avec_drone = true
			break
	.apply_objects_display(all_objects, character)
	_ethmc_avec_drone = false


func apply_items_appearance(all_items: Array) -> void:
	.apply_items_appearance(all_items)
	for sprite in all_sprites_appearance:
		if is_instance_valid(sprite) and sprite.texture != null \
				and sprite.texture.resource_path.ends_with("ethmc_radiocommande.png"):
			sprite.visible = _ethmc_avec_drone
