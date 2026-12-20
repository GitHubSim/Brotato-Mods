extends Control

# =============================================================================
#  Fenêtre d'évolution de la Faucheuse d'âmes : ce que la hache va devenir,
#  et le prix à payer. S'ouvre au clic sur « Évolution ».
#
#  Où elle se pose (c'est la boutique qui l'ajoute) :
#   - SOLO : dernier enfant de la boutique (un Control plein écran) ; en
#     Godot le dernier enfant est dessiné par-dessus les autres. Le voile
#     (« Voile », ColorRect) couvre tout et bloque les clics derrière.
#   - COOP : dernier enfant de la colonne du joueur (CoopShopPlayerContainer,
#     un PanelContainer). Un PanelContainer étire TOUS ses enfants à sa
#     taille : la fenêtre couvre exactement la colonne de ce joueur, les
#     autres continuent leurs achats. La colonne est étroite : on n'y montre
#     que la fiche de la hache suivante (GridContainer à 1 colonne).
#
#  La racine est un simple Control : contrairement à un Container, il ne
#  remonte pas la taille de ses enfants, donc la fenêtre n'agrandit jamais
#  la colonne du joueur.
#
#  Le style du cadre vient du thème du jeu (base_theme.tres, posé sur la
#  racine) : pour une bordure maison, mettre un StyleBox dans
#  « Custom Styles > Panel » du nœud Cadre.
#
#  Manette : Utils.focus_player_control() (fonction du jeu) donne le focus
#  au bon endroit, vrai focus en solo, émulateur du joueur en coop.
#  Annuler (bouton B / Échap) ferme la fenêtre.
#
#  Après « Confirmer », la boutique fait évoluer la hache puis appelle
#  jouer_cinematique() : la cinématique (content/evolution/) se joue
#  par-dessus, puis la fiche de la nouvelle hache se révèle (vraies stats,
#  malédiction comprise). « Confirmer » (ou B) ferme alors la fenêtre :
#  signal cinematique_finie.
# =============================================================================

signal confirmee(player_index)
signal annulee(player_index)
signal cinematique_finie(player_index)

const CINEMATIQUE = preload("res://mods-unpacked/Ethinil-Berserker/content/evolution/ethbk_cinematique_evolution.gd")

const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")

var player_index: int = 0
var _hache_avant = null
var _cinematique = null
var _revelee = false
var _en_colonne = false

onready var _fiches: GridContainer = $"%Fiches"
onready var _fiche_actuelle = $"%FicheActuelle"
onready var _fleche: Label = $"%Fleche"
onready var _fiche_suivante = $"%FicheSuivante"
onready var _ames: Label = $"%Ames"
onready var _prix: Label = $"%Prix"
onready var _alerte: Label = $"%Alerte"
onready var _annuler = $"%Annuler"
onready var _confirmer = $"%Confirmer"
# « Âmes absorbées : » en rouge (couleur du titre) puis « x / y » en blanc :
# un Label n'a qu'UNE couleur, alors on en met deux côte à côte dans une
# HBoxContainer, créée en code à la place du Label « Ames » de la scène
const COULEUR_TITRE = Color(1, 0.122, 0.31)
var _ames_ligne: HBoxContainer = null
var _ames_valeur: Label = null
# « Prix : » en rouge aussi (c'est un titre), même méthode que les âmes
var _prix_ligne: HBoxContainer = null
var _prix_valeur: Label = null
# Sous le prix, une ligne d'ambiance : « À vos risques et périls… »
var _risque: Label = null
# Et dessous : « Si vous évoluez maintenant, il vous restera X PV Max »
var _reste: Label = null


func _ready() -> void:
	var _e = _annuler.connect("pressed", self, "_on_annuler")
	_e = _confirmer.connect("pressed", self, "_on_confirmer")
	_alerte.add_color_override("font_color", ProgressData.settings.color_negative)
	_ames_ligne = HBoxContainer.new()
	_ames_ligne.alignment = BoxContainer.ALIGN_CENTER
	_ames_ligne.add_constant_override("separation", 8)   # l'espace entre « : » et « x / y »
	var police = _ames.get_font("font")
	var titre = Label.new()
	titre.text = "ETHBK_EVOLUTION_SOULS_TITLE"
	titre.add_color_override("font_color", COULEUR_TITRE)
	_ames_valeur = Label.new()
	for l in [titre, _ames_valeur]:
		if police != null:
			l.add_font_override("font", police)
		_ames_ligne.add_child(l)
	_ames.get_parent().add_child_below_node(_ames, _ames_ligne)
	_ames.hide()
	var prix = _ligne_titre("ETHBK_EVOLUTION_COST_TITLE", police)
	_prix_ligne = prix[0]
	_prix_valeur = prix[1]
	_prix.get_parent().add_child_below_node(_prix, _prix_ligne)
	_prix.hide()
	_risque = Label.new()
	_risque.text = "ETHBK_EVOLUTION_RISK"
	_risque.align = Label.ALIGN_CENTER
	_risque.add_color_override("font_color", COULEUR_TITRE)
	if police != null:
		_risque.add_font_override("font", police)
	_prix.get_parent().add_child_below_node(_prix_ligne, _risque)
	_reste = Label.new()
	_reste.align = Label.ALIGN_CENTER
	if police != null:
		_reste.add_font_override("font", police)
	_prix.get_parent().add_child_below_node(_risque, _reste)
	# Navigation manette : gauche / droite entre les deux boutons, et on ne
	# sort pas de la fenêtre (haut / bas restent sur place)
	for b in [_annuler, _confirmer]:
		b.focus_neighbour_top = b.get_path()
		b.focus_neighbour_bottom = b.get_path()
	_annuler.focus_neighbour_left = _annuler.get_path()
	_annuler.focus_neighbour_right = _confirmer.get_path()
	_confirmer.focus_neighbour_left = _annuler.get_path()
	_confirmer.focus_neighbour_right = _confirmer.get_path()


# Une ligne « Titre : valeur » : le titre dans la couleur des titres, la
# valeur dans la couleur normale. Un Label n'a qu'UNE couleur, alors on en
# met deux côte à côte. Renvoie [la ligne, le Label de la valeur].
func _ligne_titre(cle_titre: String, police) -> Array:
	var ligne = HBoxContainer.new()
	ligne.alignment = BoxContainer.ALIGN_CENTER
	ligne.add_constant_override("separation", 8)
	var titre = Label.new()
	titre.text = cle_titre
	titre.add_color_override("font_color", COULEUR_TITRE)
	var valeur = Label.new()
	for l in [titre, valeur]:
		if police != null:
			l.add_font_override("font", police)
		ligne.add_child(l)
	return [ligne, valeur]


# Remplit la fenêtre pour ce joueur. « en_colonne » = coop (place étroite).
func ouvrir(p_player_index: int, en_colonne: bool) -> void:
	player_index = p_player_index
	var e = ETHBK_EVOLUTION.etat(player_index)
	var actuelle = ETHBK_EVOLUTION.hache(player_index)
	var suivante = ETHBK_EVOLUTION.fiche_suivante(player_index)
	if actuelle == null or suivante == null:
		_on_annuler()
		return
	_hache_avant = actuelle

	# Les fiches : la vraie fiche d'objet du jeu (item_panel_ui.tscn)
	# AVANT l'évolution : seulement la hache actuelle, au centre. La
	# suivante reste un mystère (et ses stats ne sont pas encore les vraies :
	# le tirage de la malédiction se fait au moment d'évoluer). Elle apparaît
	# après la cinématique, en comparaison (jouer_cinematique).
	_en_colonne = en_colonne
	_fiche_actuelle.set_data(actuelle, player_index)
	_fiche_actuelle.show()
	_fiche_suivante.hide()
	_fleche.hide()
	_fiches.columns = 1

	# Les âmes et le prix
	_ames_valeur.text = "%d / %d" % [e.ames, e.seuil]
	var pv = RunData.get_player_max_health(player_index)
	# Le nom de la stat vient des traductions du JEU (« PV Max ») : si le jeu
	# le renomme un jour, notre texte suit tout seul.
	var nom_pv = tr("STAT_MAX_HP")
	# Le prix : celui de l'évolution, et à part ce que coûtent les âmes
	# manquantes (le joueur doit voir qu'il paie les DEUX d'un coup)
	if e.manque > 0:
		_prix_valeur.text = tr("ETHBK_EVOLUTION_COST_COMPLETE").format([e.prix, nom_pv, e.manque])
	elif e.paye_ames > 0:
		# 28/11 : les âmes en trop paient (tout ou partie du) prix
		_prix_valeur.text = tr("ETHBK_EVOLUTION_COST_SOULS").format([e.prix, nom_pv, e.paye_ames, e.total])
	else:
		_prix_valeur.text = tr("ETHBK_EVOLUTION_COST").format([e.total, pv, pv - e.total, nom_pv])
	# Normalement on n'arrive pas ici si on ne peut pas payer (le bouton de
	# la boutique est grisé) ; en coop, A ouvre quand même la fenêtre : on
	# dit pourquoi en une ligne
	_alerte.text = tr("ETHBK_EVOLUTION_LETHAL" if e.mortel else "ETHBK_EVOLUTION_BLOCKED").format([nom_pv])
	_alerte.visible = not e.possible
	# Les PV max à la fin, tout compris (voir pv_apres_evolution). Inutile
	# si on ne peut pas payer : l'alerte le dit déjà.
	_reste.visible = e.possible
	if e.possible:
		var reste = ETHBK_EVOLUTION.pv_apres_evolution(player_index, e)
		_reste.text = tr("ETHBK_EVOLUTION_HP_LEFT").format([reste, nom_pv])
	_confirmer.text_key = "ETHBK_EVOLUTION_COMPLETE" if e.manque > 0 else "ETHBK_CONFIRM"
	_confirmer.disabled = not e.possible

	show()
	# Le focus sur Confirmer s'il est utilisable, sinon sur Annuler
	Utils.focus_player_control(_annuler if _confirmer.disabled else _confirmer, player_index)


func _input(event: InputEvent) -> void:
	if _cinematique != null:
		return
	if visible and Utils.is_player_cancel_pressed(event, player_index):
		get_tree().set_input_as_handled()
		if _revelee:
			emit_signal("cinematique_finie", player_index)
		else:
			_on_annuler()


func _on_confirmer() -> void:
	if _revelee:
		emit_signal("cinematique_finie", player_index)
		return
	emit_signal("confirmee", player_index)


# La hache vient d'évoluer (c'est la boutique qui l'a fait) : on joue la
# cinématique, puis on révèle la fiche de la nouvelle hache
func jouer_cinematique(nouvelle) -> void:
	_annuler.hide()
	_confirmer.hide()
	_cinematique = CINEMATIQUE.new()
	var apaisee = ETHBK_EVOLUTION.stade(nouvelle) >= ETHBK_EVOLUTION.STADE_APAISE
	_cinematique.init(player_index, _hache_avant.get_icon(), nouvelle.get_icon(), apaisee)
	add_child(_cinematique)
	yield(_cinematique, "finie")
	_cinematique = null

	# La révélation : la comparaison avant / après, avec la vraie fiche de
	# la nouvelle hache (stats renforcées par la malédiction). En coop
	# (colonne étroite), les deux fiches l'une sous l'autre, sans flèche.
	_fiche_suivante.set_data(nouvelle, player_index)
	_fiche_suivante.show()
	_fleche.visible = not _en_colonne
	_fiches.columns = 1 if _en_colonne else 3
	_ames_ligne.hide()
	_risque.hide()
	_reste.hide()
	_prix_ligne.hide()
	_alerte.hide()
	_revelee = true
	_confirmer.text_key = "ETHBK_CONFIRM"
	_confirmer.disabled = false
	_confirmer.show()
	Utils.focus_player_control(_confirmer, player_index)


func _on_annuler() -> void:
	emit_signal("annulee", player_index)
