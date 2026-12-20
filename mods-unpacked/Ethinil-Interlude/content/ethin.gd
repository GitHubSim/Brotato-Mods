extends Reference

# =============================================================================
#  CE QU'UN AUTRE MOD PEUT APPELER (l'« API » du mod). Tout est « static » :
#  on n'a rien à créer, on appelle directement.
#
#      const ETHIN = preload("res://mods-unpacked/Ethinil-Interlude/content/ethin.gd")
#      # dans le _ready de son mod_main.gd :
#      ETHIN.ajouter_interlude("res://mods-unpacked/MonMod/mon_interlude.tres")
#
#  Unity : une classe statique publique. Godot 3 n'a pas de variables
#  « static » : la liste est donc accrochée à RunData, un autoload du jeu qui
#  ne disparaît jamais (set_meta = coller un post-it sur un objet).
#  Pas sur Engine : il est détruit APRÈS les scripts, et Godot plantait à la
#  fermeture du jeu.
# =============================================================================

const LISTE = "ethin_interludes"
const PARLE = "ethin_joueur_qui_parle"
const MARCHE = "ethin_marche"
const MARCHE_VITESSE = "ethin_marche_vitesse"
const VUS = "ethin_vus"
const FILTRE = "ethin_filtre"
const NOEUD_FILTRE = "EthinFiltre"


# Ajoute un interlude : le chemin de son .tres, ou la ressource déjà chargée
static func ajouter_interlude(interlude) -> void:
	if interlude is String:
		if not ResourceLoader.exists(interlude):
			ModLoaderLog.warning("Interlude introuvable : " + interlude, "Ethinil-Interlude")
			return
		interlude = load(interlude)
	if interlude == null or not interlude.has_method("peut_jouer"):
		ModLoaderLog.warning("Ce n'est pas un interlude (script ethin_interlude.gd) : " + str(interlude), "Ethinil-Interlude")
		return
	var liste = _liste()
	if not liste.has(interlude):
		liste.append(interlude)


# Les interludes à jouer avant cette vague (appelé par extensions/main.gd).
# « retries » : combien de fois on a réessayé une vague dans cette partie.
static func a_jouer(vague: int, retries: int) -> Array:
	var vus = {}
	if RunData.has_meta(VUS):
		vus = RunData.get_meta(VUS)
	# Le souvenir ne sert que pour « Réessayer la vague » : dès qu'on est
	# dans une autre vague, on l'oublie
	if vus.get("vague", -1) != vague:
		vus = {"vague": vague, "retries": retries, "reprises": {}}
	# Plus d'essais qu'au moment où on l'a vu = on vient de réessayer
	var deja_vu = retries > vus.retries
	vus.deja_vu = deja_vu
	RunData.set_meta(VUS, vus)

	var resultat = []
	for interlude in _liste():
		if not interlude.peut_jouer(vague):
			continue
		if interlude.est_une_vague():
			# Une vague bonus se joue SEULE. Après sa boutique, on revient
			# devant la même vague : la bonus est notée, on passe aux autres.
			if not bonus_faite(interlude):
				return [interlude]
			continue
		if deja_vu and not interlude.replay_on_retry and not vus.reprises.has(interlude):
			continue
		resultat.append(interlude)
	return resultat


# Mourir contre un boss puis « Réessayer la vague » : on reprend à l'étape du
# boss, sans revoir l'intro ni refaire le puzzle
static func noter_reprise(interlude, numero: int) -> void:
	RunData.get_meta(VUS).reprises[interlude] = numero


static func premiere_etape(interlude) -> int:
	var vus = RunData.get_meta(VUS)
	if not vus.deja_vu or interlude.replay_on_retry:
		return 0
	return vus.reprises.get(interlude, 0)


# Les vagues bonus déjà faites sont notées parmi les EFFETS du joueur 1 : le
# jeu les sauvegarde avec la partie (« Continuer ») et les efface quand on en
# commence une nouvelle. Au chargement, il change les clés en nombres
# (generate_hash) : on utilise donc ce nombre tout de suite.
static func _cle_bonus(interlude) -> int:
	return Keys.generate_hash("ethin_bonus_" + interlude.resource_path)


static func bonus_faite(interlude) -> bool:
	return RunData.get_player_effects(0).get(_cle_bonus(interlude), 0) > 0


static func noter_bonus(interlude) -> void:
	RunData.get_player_effects(0)[_cle_bonus(interlude)] = 1


# -----------------------------------------------------------------------------
#  FILTRES ET EFFETS (voir content/ethin_filtre.gd) : depuis un autre mod,
#  pendant la partie. Le filtre reste d'une vague à l'autre, jusqu'au
#  prochain changement ou à la fin de la partie.
#      ETHIN.poser_filtre(load("res://mods-unpacked/MonMod/mon_filtre.tres"), 1.0)
#      ETHIN.retirer_filtre(0.5)
#  Pas gardé si on quitte le jeu puis « Continuer » : le mod qui l'a posé
#  doit le reposer (dans le _ready de sa scène de combat, par exemple).
# -----------------------------------------------------------------------------

static func poser_filtre(filtre, secondes: float = 0.0) -> void:
	RunData.set_meta(FILTRE, filtre)
	# Une marque dans les effets du joueur 1 : le jeu les remet à zéro à chaque
	# nouvelle partie, le filtre d'une partie ne passe donc pas à la suivante
	if RunData.get_player_count() > 0:
		RunData.get_player_effects(0)[Keys.generate_hash(FILTRE)] = 1
	var scene = Engine.get_main_loop().current_scene
	var noeud = noeud_filtre(scene, filtre != null)
	if noeud != null:
		noeud.appliquer(filtre, secondes)


static func retirer_filtre(secondes: float = 0.0) -> void:
	poser_filtre(null, secondes)


# Le filtre de cette partie (null = aucun)
static func filtre_actuel():
	if not RunData.has_meta(FILTRE) or RunData.get_player_count() == 0:
		return null
	if RunData.get_player_effects(0).get(Keys.generate_hash(FILTRE), 0) == 0:
		return null
	return RunData.get_meta(FILTRE)


# Le calque du filtre dans une scène de combat (créé si besoin)
static func noeud_filtre(scene, creer: bool):
	if scene == null or not ("_wave_timer" in scene):
		return null
	var noeud = scene.get_node_or_null(NOEUD_FILTRE)
	if noeud == null and creer:
		noeud = load("res://mods-unpacked/Ethinil-Interlude/content/ethin_filtre_noeud.gd").new()
		noeud.name = NOEUD_FILTRE
		scene.add_child(noeud)
	return noeud


static func _liste() -> Array:
	if not RunData.has_meta(LISTE):
		RunData.set_meta(LISTE, [])
	return RunData.get_meta(LISTE)


# -----------------------------------------------------------------------------
#  Les textes des étapes (cinématique, dialogue) passent tous par ici :
#    - la traduction (clé du fichier .csv, ou texte direct) ;
#    - {perso} -> le nom du personnage du joueur qui parle (une quête que
#      toutes les patates peuvent prendre parle de « la patate jouée ») ;
#    - texte animé, seulement dans les dialogues (RichTextLabel) :
#      [tremble]…[/tremble], [ondule]…[/ondule], [tornade]…[/tornade].
#      Mêmes réglages que le mod Signature, pour que tout tremble pareil.
#      Les balises de Godot marchent aussi : [shake], [wave], [tornado]…
# -----------------------------------------------------------------------------

const TREMBLE = "[shake rate=15 level=5]"
const ONDULE = "[wave amp=40 freq=4]"
const TORNADE = "[tornado radius=2 freq=6]"


# Le joueur qui parle dans l'interlude en cours (réglé par le lecteur, voir
# joueur_qui_parle() dans ethin_interlude.gd)
static func joueur_qui_parle() -> int:
	var p = int(RunData.get_meta(PARLE)) if RunData.has_meta(PARLE) else 0
	return p if p < RunData.get_player_count() else 0


# L'étape « marche » : où chaque joueur doit aller tout seul (lu par
# extensions/player.gd). null = il obéit au joueur.
# vitesse : 1 = sa vitesse normale, 0.5 = deux fois plus lent
static func marcher_vers(player_index: int, point: Vector2, vitesse: float = 1.0) -> void:
	var t = RunData.get_meta(MARCHE) if RunData.has_meta(MARCHE) else {}
	t[player_index] = point
	RunData.set_meta(MARCHE, t)
	var v = RunData.get_meta(MARCHE_VITESSE) if RunData.has_meta(MARCHE_VITESSE) else {}
	v[player_index] = vitesse
	RunData.set_meta(MARCHE_VITESSE, v)


static func arreter_marche(player_index: int) -> void:
	if RunData.has_meta(MARCHE):
		RunData.get_meta(MARCHE).erase(player_index)
	if RunData.has_meta(MARCHE_VITESSE):
		RunData.get_meta(MARCHE_VITESSE).erase(player_index)


# 1 quand il ne marche pas tout seul
static func vitesse_marche(player_index: int) -> float:
	if not RunData.has_meta(MARCHE_VITESSE):
		return 1.0
	return RunData.get_meta(MARCHE_VITESSE).get(player_index, 1.0)


# Vague 1 : un interlude de cette vague coche « Skip Landing » ? (lu par
# extensions/player.gd, AVANT que le lecteur existe : le jeu fait atterrir
# les joueurs dans son _ready, qui passe avant le nôtre)
static func sans_atterrissage() -> bool:
	for interlude in a_jouer(RunData.current_wave, RunData.retries):
		if interlude.get("skip_landing") == true:
			return true
	return false


static func cible_marche(player_index: int):
	if not RunData.has_meta(MARCHE):
		return null
	return RunData.get_meta(MARCHE).get(player_index, null)


static func preparer_texte(cle: String, animations: bool = false) -> String:
	var texte = TranslationServer.translate(cle)
	if "{perso}" in texte:
		var perso = RunData.get_player_character(joueur_qui_parle()) if RunData.get_player_count() > 0 else null
		texte = texte.replace("{perso}", TranslationServer.translate(perso.name) if perso != null else "")
	if animations:
		texte = texte.replace("[tremble]", TREMBLE).replace("[/tremble]", "[/shake]")
		texte = texte.replace("[ondule]", ONDULE).replace("[/ondule]", "[/wave]")
		texte = texte.replace("[tornade]", TORNADE).replace("[/tornade]", "[/tornado]")
	else:
		# Un Label n'anime rien : on retire les balises au lieu de les afficher
		for balise in ["tremble", "ondule", "tornade"]:
			texte = texte.replace("[" + balise + "]", "").replace("[/" + balise + "]", "")
	return texte
