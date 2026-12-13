extends "res://items/materials/gold.gd"

# =============================================================================
#  Extension de script (ModLoader) de res://items/materials/gold.gd
#  (le matériau qu'on ramasse au sol)
#
#  Un matériau qui tombe grâce au Filon de la Pioche devient une PÉPITE D'OR :
#  - son image (un des 11 cubes du jeu) est remplacée par vacdlt_pepite.png ;
#  - sa teinte verte (« modulate » de gold.tscn) est retirée : la pépite garde
#    ses vraies couleurs ;
#  - sa valeur est multipliée par 5 : au ramassage, main.gd ajoute gold.value
#    au total du joueur (bonus de matériaux compris).
#  - un petit son de pièces joue quand elle tombe (vacdlt_pepite.wav).
#
#  Pas besoin de remettre le cube ensuite : avant chaque chute, main.gd tire
#  une nouvelle image au hasard (gold.set_texture) puis appelle drop(), et
#  reset() remet la valeur à 1 quand le matériau est recyclé. On remet juste
#  la teinte verte à chaque chute.
#
#  Comment on sait qu'un matériau vient du Filon : juste avant de le demander,
#  la Pioche note « 1 matériau Filon en attente » (voir content/weapons/pioche/pioche.gd).
#  Le prochain matériau qui tombe dans les 2 images qui suivent devient la pépite.
# =============================================================================

const VACDLT_PEPITE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/items/pepite/vacdlt_pepite.png")
const VACDLT_VALEUR_PEPITE = 5  # une pépite vaut 5 matériaux
const VACDLT_ATTENTE = "vacdlt_filon_attente"
# Son joué quand une pépite tombe. Format .wav : Godot ne le fait pas
# boucler par défaut (un .mp3 ou un .ogg, si, à l'import).
const VACDLT_SON_PEPITE = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/items/pepite/vacdlt_pepite.wav")
const VACDLT_VOLUME_SON = -6.0   # en décibels : 0 = volume d'origine, -6 = environ deux fois moins fort
const VACDLT_VARIATION_SON = 0.1 # le jeu change un peu la hauteur à chaque fois (±10 %) pour éviter la monotonie

var _vacdlt_couleur_normale = null


func drop(pos: Vector2, p_rotation: float, p_push_back_destiation: Vector2) -> void:
	if _vacdlt_couleur_normale == null:
		_vacdlt_couleur_normale = modulate  # le vert d'origine, lu une seule fois

	if _vacdlt_prendre_filon():
		modulate = Color.white
		set_texture(VACDLT_PEPITE)
		value *= VACDLT_VALEUR_PEPITE
		# Même file d'attente de sons que le jeu (main.gd joue les sons de
		# ramassage des matériaux de la même façon)
		SoundManager.play(VACDLT_SON_PEPITE, VACDLT_VOLUME_SON, VACDLT_VARIATION_SON)
	else:
		modulate = _vacdlt_couleur_normale

	.drop(pos, p_rotation, p_push_back_destiation)


# Prend un matériau « Filon » en attente, s'il y en a un de tout frais.
func _vacdlt_prendre_filon() -> bool:
	if not Engine.has_meta(VACDLT_ATTENTE):
		return false
	var attente = Engine.get_meta(VACDLT_ATTENTE)  # [nombre, image où on l'a demandé]
	if attente[0] <= 0 or Engine.get_physics_frames() - attente[1] > 2:
		Engine.set_meta(VACDLT_ATTENTE, [0, 0])
		return false
	Engine.set_meta(VACDLT_ATTENTE, [attente[0] - 1, attente[1]])
	return true
