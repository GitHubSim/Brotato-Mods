extends Reference

# =============================================================================
#  Petites icônes du Berserker sur les choix qui l'intéressent, comme le jeu
#  le fait pour la Fée (ItemService.get_icon_for_duplicate_shop_item) :
#   - tête du démon : le choix donne du VOL DE VIE (qui nourrit la
#     hache-démon), pour tout joueur qui PORTE la hache, Berserker ou non
#     (futur mod de quêtes : d'autres patates pourront l'avoir), tant
#     qu'elle n'est pas au dernier stade ;
#   - icône du Berserker : le choix donne du CRITIQUE (qui règle la rage),
#     seulement si le joueur JOUE le Berserker.
#
#  Utilisé par :
#   - extensions/shop_item.gd (boutique) ;
#   - extensions/upgrades_ui_player_container.gd (bouton « Prendre » des
#     caisses) ;
#   - extensions/upgrade_ui.gd (choix de la montée de niveau).
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const ICONE_BERSERKER = preload("res://mods-unpacked/Ethinil-Berserker/content/characters/berserker/berserker_icon.png")
const ICONE_DEMON = preload("res://mods-unpacked/Ethinil-Berserker/content/morsure/ethbk_croc_1.png")


# Les icônes à montrer pour cet objet / cette amélioration (liste vide si le
# choix ne concerne pas ce joueur)
static func pour(objet, player_index: int) -> Array:
	var icones = []
	if objet == null:
		return icones
	var hache = ETHBK_EVOLUTION.hache(player_index)
	if hache != null and ETHBK_EVOLUTION.stade(hache) < ETHBK_EVOLUTION.STADE_APAISE and donne(objet, "stat_lifesteal"):
		icones.append(ICONE_DEMON)
	if ETHBK_COMMUN.est_berserker(player_index) and donne(objet, "stat_crit_chance"):
		icones.append(ICONE_BERSERKER)
	return icones


# L'objet augmente-t-il cette stat ? (un effet avec cette clé et une valeur
# positive)
static func donne(objet, cle: String) -> bool:
	if not "effects" in objet:
		return false
	for effet in objet.effects:
		if effet != null and effet.key == cle and effet.value > 0:
			return true
	return false


# Colle plusieurs images côte à côte, toutes à la même hauteur, en UNE
# texture : un bouton (Button.icon) n'accepte qu'une seule icône.
# Les éléments peuvent être des Texture ou des Image (l'icône de la Fée du
# jeu est une Image).
static func coller(elements: Array, hauteur: int = 64, ecart: int = 6) -> ImageTexture:
	var images = []
	for e in elements:
		var img: Image = e.get_data() if e is Texture else e
		if img == null:
			continue
		img = img.duplicate()           # on ne touche pas à l'original
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)  # blend_rect veut le même format partout
		var largeur = max(1, int(round(img.get_width() * float(hauteur) / img.get_height())))
		img.resize(largeur, hauteur, Image.INTERPOLATE_LANCZOS)
		images.append(img)
	if images.empty():
		return null
	var total = 0
	for img in images:
		total += img.get_width()
	total += ecart * (images.size() - 1)
	var finale = Image.new()
	finale.create(total, hauteur, false, Image.FORMAT_RGBA8)
	var x = 0
	for img in images:
		# blend_rect (et pas blit_rect) : respecte la transparence
		finale.blend_rect(img, Rect2(Vector2.ZERO, img.get_size()), Vector2(x, 0))
		x += img.get_width() + ecart
	var texture = ImageTexture.new()
	texture.create_from_image(finale)
	return texture
