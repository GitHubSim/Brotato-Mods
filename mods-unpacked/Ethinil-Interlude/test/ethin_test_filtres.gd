extends Node2D

# =============================================================================
#  SCÈNE DE TEST DES FILTRES ET EFFETS (pour nous, pas pour les joueurs).
#  Ouvrir ethin_test_filtres.tscn dans Godot, puis F6 (« lancer la scène
#  actuelle »). Le panneau à gauche règle tout en direct.
#
#  Tout est construit en code dans _ready() : la scène .tscn ne contient
#  qu'un nœud avec ce script. (Unity : un GameObject vide avec un script qui
#  crée le reste dans Start().)
#
#  Les calques, du dessous au-dessus :
#    -10 : le fond (comme le décor du jeu)  -> filtré
#     0  : les objets + LE FILTRE           -> filtrés
#     1  : un chiffre de dégâts pour voir   -> PAS filtré (comme WorldUI)
#     2  : le panneau de réglages           -> PAS filtré (comme l'interface)
# =============================================================================

const DOSSIER = "res://mods-unpacked/Ethinil-Interlude/"
const FILTRE = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_filtre.gd")
const NOEUD_FILTRE = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_filtre_noeud.gd")
const NOMS_FILTRES = ["Aucun", "Noir et blanc", "Sépia", "Mexique", "Nuit", "Teinte"]
# [texte, nom de la variable dans ethin_filtre.gd]
const EFFETS = [["Vieux film", "film"], ["Glitch", "glitch"], ["Sous l'eau", "underwater"], ["Vignette", "vignette"], ["Pluie", "rain"], ["Neige", "snow"], ["Sang", "blood"], ["Opacité image", "image_opacity"]]

var _filtre_ecran
var _reglage = FILTRE.new()
var _choix_filtre: OptionButton
var _force: HSlider
var _teinte: ColorPickerButton
var _curseurs := {}
var _transition: HSlider
var _choix_pret: OptionButton
var _choix_image: OptionButton
var _images := []          # chemins des images proposées dans la liste
var _image_perso = null    # une image choisie avec « Autre image du projet… »
var _dialogue: FileDialog
var _prets := []
var _objets := []
var _temps := 0.0
var _en_train_de_charger := false


func _ready() -> void:
	_construire_le_decor()
	_filtre_ecran = NOEUD_FILTRE.new()
	add_child(_filtre_ecran)
	_construire_le_panneau()
	_appliquer()


# --- Le décor -----------------------------------------------------------------

func _construire_le_decor() -> void:
	var taille = get_viewport().get_visible_rect().size
	# Le fond, sur son calque à part (comme le décor du jeu)
	var fond_calque = CanvasLayer.new()
	fond_calque.layer = -10
	add_child(fond_calque)
	var fond = TextureRect.new()
	fond.texture = _degrade()
	fond.expand = true
	fond.rect_size = taille
	fond_calque.add_child(fond)
	# Des objets bien colorés, qui bougent un peu
	var noms = ["gemme_allumee", "gemme_eteinte", "dalle", "lumiere", "gemme_allumee", "statue_bas", "statue_droite"]
	for i in noms.size():
		var s = Sprite.new()
		s.texture = load(DOSSIER + "placeholders/ethin_" + noms[i] + ".png")
		var h = 140.0 if i < 5 else 320.0
		s.scale = Vector2.ONE * h / s.texture.get_height()
		s.position = Vector2(560 + (i % 5) * 230, 330 if i < 5 else 700) + (Vector2(250 * (i - 5), 0) if i >= 5 else Vector2.ZERO)
		add_child(s)
		_objets.append(s)
	# Un « chiffre de dégâts » : il ne doit JAMAIS être filtré
	var chiffres = CanvasLayer.new()
	chiffres.layer = 1
	add_child(chiffres)
	var l = Label.new()
	l.text = "-123 (pas filtré)"
	l.rect_position = Vector2(1300, 900)
	l.rect_scale = Vector2(2.5, 2.5)
	l.modulate = Color(1, 0.25, 0.25)
	chiffres.add_child(l)


# Un dégradé arc-en-ciel, pour voir ce que chaque filtre fait aux couleurs
func _degrade() -> Texture:
	var g = Gradient.new()
	g.offsets = PoolRealArray([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	g.colors = PoolColorArray([Color(0.75, 0.2, 0.2), Color(0.85, 0.6, 0.2), Color(0.3, 0.65, 0.3),
		Color(0.2, 0.5, 0.75), Color(0.5, 0.3, 0.7), Color(0.25, 0.25, 0.28)])
	var t = GradientTexture.new()
	t.gradient = g
	t.width = 512
	return t


func _process(delta: float) -> void:
	_temps += delta
	for i in _objets.size():
		_objets[i].position.y += sin(_temps * 2.0 + i) * 0.4


# --- Le panneau de réglages ---------------------------------------------------

func _construire_le_panneau() -> void:
	var calque = CanvasLayer.new()
	calque.layer = 2
	add_child(calque)
	var fond = PanelContainer.new()
	fond.rect_position = Vector2(20, 20)
	fond.rect_min_size = Vector2(400, 0)
	calque.add_child(fond)
	var colonne = VBoxContainer.new()
	fond.add_child(colonne)

	_titre(colonne, "Filtres tout prêts (dossier filtres/)")
	_choix_pret = OptionButton.new()
	_choix_pret.add_item("—")
	var dossier = Directory.new()
	if dossier.open(DOSSIER + "filtres") == OK:
		dossier.list_dir_begin(true)
		var nom = dossier.get_next()
		while nom != "":
			# Dans le jeu exporté, les .tres deviennent des .tres.remap
			nom = nom.replace(".remap", "")
			if nom.ends_with(".tres") and not _prets.has(nom):
				_prets.append(nom)
			nom = dossier.get_next()
	_prets.sort()
	for nom in _prets:
		_choix_pret.add_item(nom.replace("ethin_filtre_", "").replace(".tres", "").replace("_", " "))
	_choix_pret.connect("item_selected", self, "_sur_pret")
	colonne.add_child(_choix_pret)

	_titre(colonne, "Filtre (un seul)")
	_choix_filtre = OptionButton.new()
	for nom in NOMS_FILTRES:
		_choix_filtre.add_item(nom)
	_choix_filtre.connect("item_selected", self, "_sur_changement")
	colonne.add_child(_choix_filtre)
	_force = _curseur(colonne, "Force du filtre", 1.0)
	_teinte = ColorPickerButton.new()
	_teinte.color = _reglage.tint_color
	_teinte.edit_alpha = false
	_teinte.rect_min_size = Vector2(0, 30)
	_teinte.connect("color_changed", self, "_sur_changement")
	colonne.add_child(_teinte)

	_titre(colonne, "Effets (autant qu'on veut)")
	for effet in EFFETS:
		_curseurs[effet[1]] = _curseur(colonne, effet[0], 0.0)

	_titre(colonne, "Image posée sur l'écran (effet Image)")
	_choix_image = OptionButton.new()
	_choix_image.add_item("Aucune")
	# Les images d'exemple : tous les placeholders/ethin_cadre_*.png
	var dossier_images = Directory.new()
	if dossier_images.open(DOSSIER + "placeholders") == OK:
		dossier_images.list_dir_begin(true)
		var fichier = dossier_images.get_next()
		while fichier != "":
			# Dans le jeu exporté, seul le .import reste à côté de l'image
			fichier = fichier.replace(".import", "")
			if fichier.begins_with("ethin_cadre_") and fichier.ends_with(".png") and not _images.has(DOSSIER + "placeholders/" + fichier):
				_images.append(DOSSIER + "placeholders/" + fichier)
			fichier = dossier_images.get_next()
	_images.sort()
	for chemin in _images:
		_choix_image.add_item(chemin.get_file().replace("ethin_cadre_", "").replace(".png", "").replace("_", " "))
	_choix_image.add_item("Autre image du projet…")
	_choix_image.connect("item_selected", self, "_sur_image")
	colonne.add_child(_choix_image)
	# La fenêtre « ouvrir un fichier », limitée au projet (res://)
	_dialogue = FileDialog.new()
	_dialogue.mode = FileDialog.MODE_OPEN_FILE
	_dialogue.access = FileDialog.ACCESS_RESOURCES
	_dialogue.filters = PoolStringArray(["*.png ; Images PNG"])
	_dialogue.rect_min_size = Vector2(900, 600)
	_dialogue.connect("file_selected", self, "_sur_fichier_choisi")
	calque.add_child(_dialogue)

	_titre(colonne, "Transition (secondes)")
	_transition = _curseur(colonne, "", 0.0, 3.0)

	var bouton = Button.new()
	bouton.text = "Tout remettre à zéro"
	bouton.connect("pressed", self, "_remettre_a_zero")
	colonne.add_child(bouton)


func _titre(colonne: Control, texte: String) -> void:
	var l = Label.new()
	l.text = texte
	l.modulate = Color(1, 0.85, 0.3)
	colonne.add_child(l)


func _curseur(colonne: Control, texte: String, valeur: float, maxi: float = 1.0) -> HSlider:
	var ligne = HBoxContainer.new()
	colonne.add_child(ligne)
	if texte != "":
		var l = Label.new()
		l.text = texte
		l.rect_min_size = Vector2(130, 0)
		ligne.add_child(l)
	var c = HSlider.new()
	c.min_value = 0.0
	c.max_value = maxi
	c.step = 0.05
	c.value = valeur
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(c)
	var chiffre = Label.new()
	chiffre.text = str(valeur)
	chiffre.rect_min_size = Vector2(40, 0)
	ligne.add_child(chiffre)
	c.connect("value_changed", self, "_sur_curseur", [chiffre])
	return c


func _sur_curseur(valeur: float, chiffre: Label) -> void:
	chiffre.text = str(stepify(valeur, 0.05))
	_sur_changement()


# Le « _ » : Godot envoie une valeur qu'on n'utilise pas
func _sur_changement(_x = null) -> void:
	if _en_train_de_charger:
		return
	_appliquer()


# Les curseurs -> une ressource ethin_filtre.gd -> le filtre à l'écran
func _appliquer() -> void:
	_reglage = FILTRE.new()
	_reglage.filter = _choix_filtre.selected
	_reglage.filter_strength = _force.value
	_reglage.tint_color = _teinte.color
	for effet in EFFETS:
		_reglage.set(effet[1], _curseurs[effet[1]].value)
	# L'effet « Image » : l'image choisie dans la liste (ou aucune)
	_reglage.image = _image_choisie()
	_filtre_ecran.appliquer(_reglage, _transition.value)


# Un filtre tout prêt : on le charge, et les curseurs prennent ses valeurs
func _sur_pret(index: int) -> void:
	if index == 0:
		return
	var pret = load(DOSSIER + "filtres/" + _prets[index - 1])
	_en_train_de_charger = true
	_choix_filtre.select(pret.filter)
	_force.value = pret.filter_strength
	_teinte.color = pret.tint_color
	for effet in EFFETS:
		_curseurs[effet[1]].value = pret.get(effet[1]) if pret.image != null or effet[1] != "image_opacity" else 0.0
	_montrer_image(pret.image)
	_en_train_de_charger = false
	_appliquer()


func _remettre_a_zero() -> void:
	_en_train_de_charger = true
	_choix_pret.select(0)
	_choix_filtre.select(0)
	_force.value = 1.0
	for effet in EFFETS:
		_curseurs[effet[1]].value = 0.0
	_choix_image.select(0)
	_image_perso = null
	_en_train_de_charger = false
	_appliquer()


# --- L'image de l'effet « Image » ---------------------------------------------

# Ce qui est choisi dans la liste : 0 = aucune, puis les exemples, puis
# « Autre image du projet… » (la dernière ligne)
func _image_choisie() -> Texture:
	var index = _choix_image.selected
	if index <= 0:
		return null
	if index <= _images.size():
		return load(_images[index - 1]) as Texture
	return _image_perso


func _sur_image(index: int) -> void:
	if index == _images.size() + 1:
		# « Autre image du projet… » : on ouvre la fenêtre de choix
		_dialogue.popup_centered()
		return
	_rendre_visible()
	_sur_changement()


func _sur_fichier_choisi(chemin: String) -> void:
	var texture = load(chemin)
	if not texture is Texture:
		return
	_image_perso = texture
	_rendre_visible()
	_sur_changement()


# Une image choisie alors que le curseur est à 0 ne se verrait pas : on le
# met à fond (le joueur peut toujours le baisser ensuite)
func _rendre_visible() -> void:
	if _choix_image.selected > 0 and _curseurs["image_opacity"].value == 0.0:
		_curseurs["image_opacity"].value = 1.0


# Un filtre tout prêt avec une image : on la sélectionne dans la liste
func _montrer_image(texture) -> void:
	if texture == null:
		_choix_image.select(0)
		return
	var i = _images.find(texture.resource_path)
	if i >= 0:
		_choix_image.select(i + 1)
	else:
		_image_perso = texture
		_choix_image.select(_images.size() + 1)
