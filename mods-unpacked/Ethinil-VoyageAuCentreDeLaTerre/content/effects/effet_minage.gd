extends NullEffect

# =============================================================================
#  Effet « Perce-armure » : se place dans les Effects d'une arme.
#
#  Les coups de cette arme ignorent l'armure de la cible : ennemis, boss,
#  et aussi les rochers du Mineur (qui cassent donc plus vite).
#
#  Il hérite de NullEffect (un effet du jeu qui ne fait rien quand on équipe
#  l'arme) : la pelle et la torche font pareil. Un effet normal essaierait
#  d'ajouter sa valeur à une stat du joueur et ferait planter le jeu, puisque
#  la stat « vacdlt_minage » n'existe pas.
#
#  Ce script ne fait que « marquer » l'arme. Ce sont les cibles qui lisent la
#  marque quand elles reçoivent un coup :
#    - les ennemis et boss : content/effects/perce_armure/vacdlt_perce_armure_behavior.gd
#    - les rochers : content/entities/rocher/rocher.gd
#
#  L'identifiant reste « vacdlt_minage » (l'ancien nom de l'effet) pour que les
#  parties sauvegardées avec une Pioche se rechargent sans problème.
#  « Value » n'est plus utilisée.
# =============================================================================

const ID = "vacdlt_minage"


# Identifiant utilisé par le jeu pour retrouver ce type d'effet quand il
# recharge une partie sauvegardée (d'où l'enregistrement dans mod_main.gd).
static func get_id() -> String:
	return ID


# Le texte (EFFECT_VACDLT_MINAGE) n'a pas de « {0} » à remplir
func get_args(_player_index: int) -> Array:
	return []


func get_args_tool() -> Array:
	return []


# Petits outils partagés : le coup vient-il d'une arme perce-armure ?
static func coup_perce_armure(args) -> bool:
	if args == null:
		return false
	return hitbox_perce_armure(args.hitbox)


static func hitbox_perce_armure(hitbox) -> bool:
	if hitbox == null or not is_instance_valid(hitbox):
		return false
	for effect in hitbox.effects:
		if effect != null and effect.has_method("get_id") and effect.get_id() == ID:
			return true
	return false
