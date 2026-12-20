extends Node

# =============================================================================
#  LE LECTEUR : joue les étapes l'une après l'autre, puis lance la vague.
#  Créé par extensions/main.gd, il se supprime à la fin.
#
#  L'astuce : la scène de la vague est déjà là (décor, personnages, armes),
#  mais la vague est RETENUE :
#    - son chrono est en pause ;
#    - le WaveManager, qui fait apparaître les ennemis, est arrêté ;
#    - les structures (tourelles, mines) ne sont pas posées ;
#    - la pluie de balles (« bullet hell »), s'il y en a une, est rangée.
#
#  Un GROUPE = les étapes qui se jouent en même temps : une étape dont
#  « Play With Next » est coché part avec la suivante.
#
#  Déroulé :  _process (délai) -> _groupe_suivant -> _lancer_groupe
#                                      ^                    |
#                                      '--- _verifier_fin <-'   … -> _fin
# =============================================================================

const ETHIN_API = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")
const ECRAN = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_ecran.gd")
const CAMERA = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin_camera.gd")

# Tout passer : garder le bouton de validation appuyé ce temps-là
const MAINTIEN = 0.8
# On ignore les boutons au tout début : un double appui sur « Go » en
# boutique passerait la 1re phrase sans qu'on la voie
const DELAI_BOUTONS = 0.5

# Pour les étapes : le calque à l'écran et la caméra (voir ces 2 scripts)
var ecran = null
var camera = null

var _main = null           # la scène de combat
var _etapes: Array = []    # toutes les étapes à jouer
var _origines: Array = []  # pour chacune : [son interlude, son numéro dedans]
var _numero: int = 0       # la prochaine étape
var _noeuds: Array = []    # les nœuds du groupe en cours
var _attente: float = 0.0
var _commence: bool = false
var _temps: float = 0.0
var _objets: Dictionary = {}  # recette d'une étape -> ses objets sur la carte
var _laches: Array = []       # objets lâchés par un boss
var _au_sol: Array = []       # rayons de lumière…
var _appui: float = -1.0   # depuis quand le bouton est tenu (-1 = relâché)
var _passable: bool = false
var _fige: bool = false
var _bonus = null          # l'interlude, s'il compte comme une vague
var _pluies: Array = []      # les « bullet hell » rangés
var _finit: bool = false
var _armes_rangees: Array = []   # [nœud, visible, process, physics process]
var _desarme: bool = false
var _armes_montrees: Array = []   # armes ramassées : visibles même désarmé
var _seul_qui_parle: bool = false
var _veut_barres: bool = false
var _ui_cachee: Array = []
# Pendant les barres noires (une cinématique), l'interface du jeu est cachée :
# tout le calque « UI » de la scène, jauges des mods comprises, SAUF ces
# éléments-là (menus, fenêtres, effets d'écran)
const GARDER_UI = ["ShiftTimeVisualEffect", "DamageVignette", "DimScreen", "UpgradesUI",
	"CoopUpgradesUI", "PauseMenu", "ChallengeCompletedUI", "InfoPopup", "RetryWave"]
var _caches: Array = []   # [joueur, visible, process, physics process]
var _filtre_avant = null      # le filtre à remettre à la fin
var _filtre_a_remettre := false


func init(main, interludes: Array) -> void:
	_main = main
	var _e = _main._pause_menu.connect("paused", self, "_sur_pause")
	_e = _main._pause_menu.connect("unpaused", self, "_sur_reprise")
	# Qui parle (répliques « Current Player », {perso}) : le 1er interlude décide
	RunData.set_meta(ETHIN_API.PARLE, interludes[0].joueur_qui_parle())
	for interlude in interludes:
		_attente = max(_attente, interlude.start_delay)
		if interlude.est_une_vague():
			_bonus = interlude
		_seul_qui_parle = _seul_qui_parle or interlude.only_speaker_visible
		# 0, sauf si on réessaie après être mort contre un boss
		for i in range(ETHIN_API.premiere_etape(interlude), interlude.steps.size()):
			if interlude.steps[i] != null:
				_etapes.append(interlude.steps[i])
				_origines.append([interlude, i])
	ecran = ECRAN.new()
	ecran.init(main, interludes[0].bar_height, interludes[0].bar_seconds)
	camera = CAMERA.new()
	camera.main = main


func _ready() -> void:
	_retenir_la_vague(true)
	add_child(ecran)
	add_child(camera)
	if _bonus != null:
		_main._current_wave_label.text = tr("ETHIN_VAGUE_BONUS")
	for etape in _etapes:
		if not _objets.has(etape):
			_objets[etape] = []
			etape.installer(self)
	poser_les_structures(false)
	_cacher_les_autres(true)
	_regler_armes(_groupe_a_partir_de(0))
	# Le 1er groupe se prépare tout de suite : si l'interlude s'ouvre par un
	# fondu, l'écran doit être noir AVANT la 1re image
	for etape in _groupe_a_partir_de(0):
		etape.preparer(self)
		_veut_barres = _veut_barres or etape.show_bars


func _process(delta: float) -> void:
	# Chaque image : une jauge d'un mod peut apparaître après nous
	_cacher_interface(_veut_barres and not _finit)
	# Jeu figé : la scène de combat est en pause, donc elle ne regarde plus
	# la touche Pause. On le fait à sa place (même fonction que le jeu).
	if _fige and not _finit:
		_main._check_for_pause()
	if not _commence:
		# La 1re image compte aussi le chargement de la scène (parfois 0,5 s) :
		# on la limite, sinon le délai serait fini avant d'avoir commencé
		_attente -= min(delta, 0.05)
		if _attente <= 0.0:
			_commence = true
			_groupe_suivant()
		return
	# Tous les joueurs sont morts (contre un boss) : le jeu a pris la main
	if _main._cleaning_up and not _finit:
		_abandonner()
		return
	_temps += delta
	# Bouton tenu : on remplit, et au bout on passe tout
	if _appui >= 0.0:
		_appui = _appui + delta if Input.is_action_pressed("ui_accept") else -1.0
		if _appui >= MAINTIEN:
			_appui = -1.0
			_tout_passer()
	if _finit:
		# On attend que la caméra, les barres et le fondu soient à leur place
		if not camera.occupee() and not ecran.occupe():
			set_process(false)
			_fin()
		return
	ecran.montrer_aide(_passable, clamp(_appui / MAINTIEN, 0.0, 1.0))


# N'importe quel joueur (en coop aussi) : appui court = phrase suivante,
# appui long = tout passer
func _input(event: InputEvent) -> void:
	if _finit or _temps < DELAI_BOUTONS or _noeuds.empty():
		return
	if event.is_action_pressed("ui_accept"):
		if _passable:
			_appui = 0.0
		for noeud in _noeuds.duplicate():
			noeud.appui()
		if _fige:
			get_viewport().set_input_as_handled()


# -----------------------------------------------------------------------------
#  Les groupes d'étapes
# -----------------------------------------------------------------------------

func _groupe_suivant() -> void:
	var groupe = _groupe_a_partir_de(_numero)
	_numero += groupe.size()
	if groupe.empty():
		_preparer_la_fin()
		return
	for etape in groupe:
		etape.preparer(self)

	# Une seule étape du groupe demande à figer le jeu -> il est figé.
	# Pareil pour les barres. Pour « passer », il faut que toutes l'acceptent.
	var fige = false
	var barres = false
	_passable = true
	for etape in groupe:
		fige = fige or etape.veut_figer()
		barres = barres or etape.show_bars
		_passable = _passable and etape.peut_passer()
	_veut_barres = barres
	_regler_armes(groupe)
	_figer(fige)
	# yield = attendre un signal avant la suite (Unity : yield dans une
	# coroutine). Ici : que les barres aient fini de bouger.
	if ecran.regler_barres(barres):
		yield(ecran, "barres_pretes")
	_lancer_groupe(groupe)


# L'étape n° debut, et les suivantes tant que « Play With Next » est coché
func _groupe_a_partir_de(debut: int) -> Array:
	var groupe = []
	for i in range(debut, _etapes.size()):
		groupe.append(_etapes[i])
		if not _etapes[i].play_with_next:
			break
	return groupe


func _lancer_groupe(groupe: Array) -> void:
	for etape in groupe:
		var noeud = etape.creer_noeud()
		noeud.recette = etape
		noeud.main = _main
		noeud.lecteur = self
		# L'étape prévient quand elle a fini (Unity : s'abonner à un event)
		noeud.connect("finie", self, "_sur_etape_finie", [noeud], CONNECT_DEFERRED)
		_noeuds.append(noeud)
	for noeud in _noeuds.duplicate():
		add_child(noeud)
	_verifier_fin()


func _sur_etape_finie(noeud: Node) -> void:
	if not _noeuds.has(noeud):
		return
	_noeuds.erase(noeud)
	noeud.queue_free()
	_verifier_fin()


# Le groupe est fini quand il ne reste que des étapes « d'accompagnement »
# (ex. une image affichée aussi longtemps que le dialogue dure)
func _verifier_fin() -> void:
	for noeud in _noeuds:
		if not noeud.accompagne():
			return
	_vider_groupe()
	_groupe_suivant()


func _vider_groupe() -> void:
	for noeud in _noeuds:
		noeud.queue_free()
	_noeuds.clear()


# On saute jusqu'à la prochaine étape qu'on n'a pas le droit de passer (ex.
# un futur boss), ou jusqu'à la fin
func _tout_passer() -> void:
	if not _passable or _noeuds.empty():
		return
	# Les étapes arrêtées en cours, puis celles qu'on ne verra pas
	for noeud in _noeuds:
		noeud.recette.sauter(self)
	while _numero < _etapes.size() and _etapes[_numero].peut_passer():
		_etapes[_numero].sauter(self)
		_numero += 1
	_vider_groupe()
	_groupe_suivant()


# -----------------------------------------------------------------------------
#  La fin
# -----------------------------------------------------------------------------

func _preparer_la_fin() -> void:
	_finit = true
	ecran.montrer_aide(false, 0.0)
	ranger_les_objets()
	# Tout revient en place en même temps ; _process attend que ce soit fini
	camera.rendre(ecran.duree_barres)
	ecran.regler_barres(false)
	ecran.voiler(ecran.couleur_voile(), 0.0, ecran.duree_barres)


# -----------------------------------------------------------------------------
#  Les objets posés sur la carte. Ils restent jusqu'à la fin de l'interlude
#  (la statue est encore là quand la terre tremble).
# -----------------------------------------------------------------------------

func point_de_la_carte(part: Vector2) -> Vector2:
	return camera.point_de_la_carte(part)


func poser(recette, noeud: Node2D, part: Vector2) -> void:
	noeud.position = point_de_la_carte(part)
	_main._entities_container.add_child(noeud)
	_objets[recette].append(noeud)


func objets_de(recette) -> Array:
	return _objets[recette]


# Un objet lâché par un boss : posé, et proposé à l'étape « toucher »
func lacher(recette, noeud: Node2D, point: Vector2) -> void:
	noeud.position = point
	_main._entities_container.add_child(noeud)
	_objets[recette].append(noeud)
	_laches.append(noeud)


func objets_laches() -> Array:
	var liste = []
	for noeud in _laches:
		if is_instance_valid(noeud):
			liste.append(noeud)
	return liste


# L'objet posé à cet endroit de la carte (null s'il n'y en a pas)
func objet_au_point(part: Vector2):
	var point = point_de_la_carte(part)
	for recette in _objets:
		for noeud in _objets[recette]:
			if is_instance_valid(noeud) and noeud.global_position.distance_to(point) < 5.0:
				return noeud
	return null


# Derrière les personnages
func poser_au_sol(noeud: Node2D) -> void:
	_main._gpe_container.add_child(noeud)
	_au_sol.append(noeud)


# « sauf » : un objet à garder (le futur boss, encore sur son socle)
func ranger_les_objets(sauf = null) -> void:
	for recette in _objets:
		for noeud in _objets[recette]:
			# Un objet ramassé est déjà supprimé
			if is_instance_valid(noeud) and noeud != sauf:
				noeud.partir()
	for noeud in _au_sol:
		noeud.queue_free()
	for recette in _objets:
		_objets[recette] = [sauf] if sauf != null and _objets[recette].has(sauf) else []
	_au_sol.clear()


# Appelée par l'étape Boss
func noter_reprise(recette) -> void:
	for i in _etapes.size():
		if _etapes[i] == recette:
			ETHIN_API.noter_reprise(_origines[i][0], _origines[i][1])


# -----------------------------------------------------------------------------
#  Les armes et les structures
# -----------------------------------------------------------------------------

func _regler_armes(groupe: Array) -> void:
	var armes = false
	for etape in groupe:
		armes = armes or etape.veut_armes()
	_armer(armes)


# Ranger une arme, c'est la cacher et arrêter ses fonctions _process (elle ne
# vise plus, ne tire plus). On note son état d'avant pour le remettre tel quel.
func _armer(oui: bool) -> void:
	if oui != _desarme:
		return
	_desarme = not oui
	for joueur in _main._players:
		if not is_instance_valid(joueur) or joueur.dead:
			continue
		# Minuteurs « toutes les X secondes » du joueur : pas de gains gratuits
		# en se promenant
		joueur._one_second_timer.paused = not oui
		joueur._lose_health_timer.paused = not oui
		if not oui:
			for noeud in [joueur._weapons_container] + joueur.current_weapons:
				_armes_rangees.append([noeud, noeud.visible, noeud.is_processing(), noeud.is_physics_processing()])
				noeud.set_process(false)
				noeud.set_physics_process(false)
			joueur._weapons_container.hide()
		_appliquer_armes_montrees()
	if oui:
		for etat in _armes_rangees:
			if is_instance_valid(etat[0]):
				etat[0].visible = etat[1]
				etat[0].set_process(etat[2])
				etat[0].set_physics_process(etat[3])
		_armes_rangees.clear()


# Un objet ramassé devient une arme du joueur (« Weapon Id » de l'objet).
# Rend false s'il n'a pas cette arme (l'objet est alors traité normalement).
func montrer_arme(joueur, weapon_id: String) -> bool:
	if joueur == null or not is_instance_valid(joueur):
		return false
	var trouvee = false
	for arme in joueur.current_weapons:
		if arme.weapon_id == weapon_id and not _armes_montrees.has(arme):
			_armes_montrees.append(arme)
			trouvee = true
	if trouvee:
		_appliquer_armes_montrees()
	return trouvee


# Désarmé : le support d'armes du joueur est montré, mais seulement les armes
# ramassées sont visibles. Rien ne tourne (_process coupé) : elles restent à
# leur place de repos. Les états notés dans _armes_rangees les remettront
# comme avant à la fin.
func _appliquer_armes_montrees() -> void:
	if not _desarme:
		return
	for arme in _armes_montrees:
		if not is_instance_valid(arme):
			continue
		var joueur = arme.get_parent()
		while joueur != null and not ("current_weapons" in joueur):
			joueur = joueur.get_parent()
		if joueur == null:
			continue
		joueur._weapons_container.show()
		for autre in joueur.current_weapons:
			autre.visible = _armes_montrees.has(autre)


# Tourelles, mines et familiers : le jeu les pose chaque seconde. Arrêté
# pendant l'interlude, sauf contre un boss.
func poser_les_structures(oui: bool) -> void:
	_main._entity_spawner._structure_timer.paused = not oui


# Partie perdue pendant l'interlude : on range tout sans rien relancer, le jeu
# affiche son écran « Réessayer » ou la fin de la partie
func _abandonner() -> void:
	_finit = true
	_remettre_le_filtre(0.0)
	_cacher_les_autres(false)
	_cacher_interface(false)
	set_process(false)
	_vider_groupe()
	ranger_les_objets()
	camera.relacher()
	_figer(false)
	queue_free()


func _fin() -> void:
	camera.relacher()
	_remettre_le_filtre(0.6)
	_cacher_les_autres(false)
	_cacher_interface(false)
	if _bonus != null:
		ETHIN_API.noter_bonus(_bonus)
		# Comme le Sablier : on recule d'une vague. La boutique qui vient
		# est donc celle de la vague d'avant, et la suivante est bien la
		# vague prévue. À faire AVANT la fin du chrono : sinon, une bonus
		# avant la vague 20 serait prise pour la 20 gagnée.
		RunData.current_wave -= 1
		_main.ethin_sans_boutique = not _bonus.shop_after
		# Pas d'ennemis : le WaveManager reste arrêté. On fait finir le
		# chrono tout de suite, et le jeu déroule sa fin de vague normale.
		_main._wave_timer.paused = false
		_main._wave_timer.half_wave_timer.paused = false
		_main._wave_timer.start(0.1)
	else:
		_retenir_la_vague(false)
		poser_les_structures(true)
		if _main._entity_spawner._base_structures_spawned:
			# Déjà posées contre un boss : le 1er passage doit tomber APRÈS la
			# 1re seconde de la vague (à 0, il poserait une mine de trop)
			_main._entity_spawner._structure_timer.start(1.02)
	_armer(true)
	_figer(false)
	# Le joueur a changé de fenêtre pendant l'interlude : le menu Pause
	# s'ouvre maintenant, au lieu de lancer la vague sans lui
	if not OS.is_window_focused():
		_main._on_game_lost_focus()
	queue_free()


# Étape « changer de filtre ». Pas gardé après l'interlude : on note le filtre
# d'AVANT le premier changement, pour le remettre à la fin.
func changer_filtre(filtre, secondes: float, garder: bool) -> void:
	if garder:
		_filtre_a_remettre = false
	elif not _filtre_a_remettre:
		_filtre_avant = ETHIN_API.filtre_actuel()
		_filtre_a_remettre = true
	ETHIN_API.poser_filtre(filtre, secondes)


func _remettre_le_filtre(secondes: float) -> void:
	if _filtre_a_remettre:
		_filtre_a_remettre = false
		ETHIN_API.poser_filtre(_filtre_avant, secondes)


func _cacher_interface(oui: bool) -> void:
	if not oui:
		for element in _ui_cachee:
			if is_instance_valid(element):
				element.show()
		_ui_cachee.clear()
		return
	var ui = _main.get_node_or_null("UI")
	if ui == null:
		return
	for element in ui.get_children():
		# Déjà caché (par nous ou par le jeu) : on n'y touche pas
		if not (element is CanvasItem) or not element.visible or element.name in GARDER_UI:
			continue
		_ui_cachee.append(element)
		element.hide()


# « Only Speaker Visible » : les autres joueurs sont cachés et figés (plus
# de _process ni de _physics_process : ils ne bougent plus, n'écoutent plus
# leur manette). On note leur état pour le remettre tel quel.
func _cacher_les_autres(oui: bool) -> void:
	if not oui:
		for etat in _caches:
			if is_instance_valid(etat[0]):
				etat[0].visible = etat[1]
				etat[0].set_process(etat[2])
				etat[0].set_physics_process(etat[3])
		_caches.clear()
		return
	if not _seul_qui_parle:
		return
	var qui_parle = ETHIN_API.joueur_qui_parle()
	for joueur in _main._players:
		if not is_instance_valid(joueur) or joueur.player_index == qui_parle:
			continue
		_caches.append([joueur, joueur.visible, joueur.is_processing(), joueur.is_physics_processing()])
		joueur.hide()
		joueur.set_process(false)
		joueur.set_physics_process(false)


func _retenir_la_vague(oui: bool) -> void:
	_main._wave_timer.paused = oui
	_main._wave_timer.half_wave_timer.paused = oui
	_main._wave_manager.set_physics_process(not oui)
	# La pluie de balles est un nœud à part, lancé dès le début de la vague :
	# on le sort de la scène, puis on l'y remet
	if oui:
		for noeud in _main._enemy_projectiles.get_children():
			if noeud is BulletHell:
				_main._enemy_projectiles.remove_child(noeud)
				_pluies.append(noeud)
	else:
		for noeud in _pluies:
			_main._enemy_projectiles.add_child(noeud)
		_pluies.clear()


func _figer(oui: bool) -> void:
	# Jeu figé : l'interlude continue quand même (PROCESS). Sinon, il
	# s'arrête avec le jeu quand on ouvre le menu Pause (STOP). Les étapes,
	# enfants de ce nœud, suivent toutes seules (INHERIT).
	pause_mode = Node.PAUSE_MODE_PROCESS if oui else Node.PAUSE_MODE_STOP
	if oui != _fige:
		_fige = oui
		get_tree().paused = oui


# Sécurité : si la scène disparaît en plein interlude, le jeu ne doit pas
# rester figé
# Menu Pause ouvert pendant que le jeu est figé : l'interlude s'arrête aussi
# (STOP + arbre en pause = plus de _process, plus de _input, étapes comprises)
func _sur_pause() -> void:
	if _fige:
		pause_mode = Node.PAUSE_MODE_STOP


# « Reprendre » remet get_tree().paused à false : on refige le jeu
func _sur_reprise() -> void:
	if _fige and not _finit:
		pause_mode = Node.PAUSE_MODE_PROCESS
		get_tree().paused = true


func _exit_tree() -> void:
	if _fige:
		_fige = false
		get_tree().paused = false
	# Pas remises (vague bonus) : un nœud hors de la scène doit
	# être supprimé à la main
	for noeud in _pluies:
		noeud.free()
	_pluies.clear()
