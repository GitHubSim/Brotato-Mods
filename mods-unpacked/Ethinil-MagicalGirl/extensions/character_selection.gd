extends "res://ui/menus/run/character_selection.gd"

# =============================================================================
#  Écran de choix du perso : débloque les persos que nos défis donnent en
#  récompense, si le défi est déjà réussi.
#
#  Pourquoi ici et pas seulement dans mod_main.gd ? Le jeu (re)charge la
#  sauvegarde du profil APRÈS le _ready() des mods (« --- Load game file ---
#  » dans les journaux, juste après « Ethinil-MagicalGirl: Ready »). Ce
#  rechargement remplace la liste des persos débloqués : ce que mod_main.gd y
#  avait ajouté est perdu. Le jeu ne remet ensuite que les persos
#  « Unlocked By Default ».
#
#  Ici, on passe juste avant que l'écran lise la liste des persos débloqués :
#  la sauvegarde est forcément chargée.
# =============================================================================

const ETHMG_DEFIS_PERSOS = [
	"res://mods-unpacked/Ethinil-MagicalGirl/content/challenges/chal_mg_magical_girl.tres",
]


func _get_unlocked_elements(player_index: int) -> Array:
	_ethmg_debloquer_recompenses()
	return ._get_unlocked_elements(player_index)


func _ethmg_debloquer_recompenses() -> void:
	var a_change = false
	for chemin in ETHMG_DEFIS_PERSOS:
		var defi = load(chemin)
		if defi == null or defi.reward == null:
			continue
		defi._generate_hashes()
		if not ChallengeService.is_challenge_completed(defi.my_id_hash):
			continue
		defi.reward._generate_hashes()
		if not ProgressData.characters_unlocked.has(defi.reward.my_id_hash):
			ProgressData.characters_unlocked.push_back(defi.reward.my_id_hash)
			a_change = true
	# On sauvegarde pour que ce soit définitif
	if a_change:
		ProgressData.save()
