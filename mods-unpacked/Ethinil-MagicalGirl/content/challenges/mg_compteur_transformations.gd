extends Reference

# =============================================================================
#  Défi « Cœur d'héroïne » : le compteur de transformations.
#
#  X transformations au total, toutes parties et tous joueurs confondus. Le
#  jeu ne sait pas compter ça et on ne peut pas ajouter de case à SA
#  sauvegarde : on garde le compteur dans un petit fichier à nous.
#  « user:// » = le dossier de données du jeu sur le PC (l'équivalent de
#  Application.persistentDataPath en Unity).
#
#  Rangé dans son propre script (et plus seulement dans extensions/main.gd)
#  pour pouvoir aussi vérifier le défi AU DÉMARRAGE du jeu, depuis
#  mod_main.gd : si le compteur a déjà atteint l'objectif mais que le défi
#  n'a pas été validé (ancien bug, jeu fermé au mauvais moment…), il l'est
#  au lancement suivant.
#
#  Utilisation :  var compteur = preload(".../mg_compteur_transformations.gd").new()
#                 compteur.ajouter(1)      # après une transformation
#                 compteur.verifier()      # valide le défi si l'objectif est atteint
# =============================================================================

const FICHIER = "user://ethmg_compteur.save"
const CHEMIN_DEFI = "res://mods-unpacked/Ethinil-MagicalGirl/content/challenges/chal_mg_transformations.tres"
const LOG_NAME = "Ethinil-MagicalGirl"


# Nombre de transformations comptées jusqu'ici
func nombre() -> int:
	return int(_lire().get("transformations", 0))


# Ajoute des transformations au compteur, puis vérifie le défi
func ajouter(n: int) -> void:
	var donnees = _lire()
	donnees["transformations"] = int(donnees.get("transformations", 0)) + n
	_ecrire(donnees)
	ModLoaderLog.info("Cœur d'héroïne : %d transformation(s) comptée(s)" % donnees["transformations"], LOG_NAME)
	verifier()


# Met à jour la progression affichée dans le menu des défis (« 7/20 ») et
# valide le défi si l'objectif est atteint.
func verifier() -> void:
	var defi = load(CHEMIN_DEFI)
	if defi == null:
		return
	defi._generate_hashes()
	var total = nombre()
	# value = le nombre à atteindre (20), réglable dans l'Inspecteur du défi
	var objectif = int(defi.value)
	# La description du défi affiche ses « additional_args » ({2} dans le
	# CSV) : on y met la progression. Rien n'est écrit sur le disque.
	defi.additional_args = ["%d/%d" % [int(min(total, objectif)), objectif]]
	# Valider le défi fait SAUVEGARDER le jeu. Au démarrage (mod_main.gd),
	# le mod est chargé AVANT la sauvegarde du joueur : ProgressData est
	# encore vide (ni défis réussis, ni « has_run_state »). Sauvegarder à ce
	# moment-là fait planter le jeu (serialize_run_state)… et écraserait la
	# progression du joueur par une sauvegarde vide. On attend donc que la
	# sauvegarde soit chargée : la vérification sera refaite au début de
	# chaque partie (extensions/main.gd).
	if not _sauvegarde_chargee():
		return
	if total >= objectif and not ChallengeService.is_challenge_completed(defi.my_id_hash):
		ModLoaderLog.info("Cœur d'héroïne réussi : la Montre-cœur est débloquée", LOG_NAME)
		# Le jeu fait tout le reste : déblocage de la récompense (la Montre),
		# sauvegarde, et popup « Défi réussi » en bas de l'écran
		ChallengeService.complete_challenge(defi.my_id_hash)


# La sauvegarde du joueur est-elle chargée ? Le jeu remplit
# ProgressData.saved_run_state dans son _ready(), qui passe APRÈS les mods.
func _sauvegarde_chargee() -> bool:
	return ProgressData.saved_run_state.has("has_run_state")


# Le fichier contient un petit dictionnaire au format JSON, par exemple
# {"transformations": 7}. S'il n'existe pas encore : dictionnaire vide.
func _lire() -> Dictionary:
	var fichier = File.new()
	if not fichier.file_exists(FICHIER):
		return {}
	if fichier.open(FICHIER, File.READ) != OK:
		ModLoaderLog.warning("Impossible de lire " + FICHIER, LOG_NAME)
		return {}
	var resultat = JSON.parse(fichier.get_as_text())
	fichier.close()
	if resultat.error != OK or typeof(resultat.result) != TYPE_DICTIONARY:
		ModLoaderLog.warning("Fichier compteur illisible : " + FICHIER, LOG_NAME)
		return {}
	return resultat.result


func _ecrire(donnees: Dictionary) -> void:
	var fichier = File.new()
	if fichier.open(FICHIER, File.WRITE) != OK:
		ModLoaderLog.warning("Impossible d'écrire " + FICHIER, LOG_NAME)
		return
	fichier.store_string(to_json(donnees))
	fichier.close()
