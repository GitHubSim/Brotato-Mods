extends "res://ui/menus/ingame/character_panel_ui.gd"

# =============================================================================
#  Grand panneau du personnage (écran de sélection du perso et de l'arme) :
#  pour 8R0-DR1LL, on montre la GRANDE IMAGE (le pilote devant son épave) au
#  lieu de la patate dessinée en direct.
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


func set_data(p_item_data: ItemParentData, _player_index: int) -> void:
	# D'abord le panneau normal du jeu, puis notre retouche
	.set_data(p_item_data, _player_index)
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
	if donnees != null and ETHMC_PORTRAITS.has(donnees.my_id) and not etroit:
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
