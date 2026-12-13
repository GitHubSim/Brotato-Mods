extends "res://entities/units/neutral/neutral.gd"

# =============================================================================
#  Rocher (Mineur) : un neutre comme l'arbre.
#
#  Rappel : un neutre (arbre, rocher) meurt dès que l'une de ces conditions
#  est remplie :
#    - ses PV tombent à 0 (les dégâts passent par l'armure, comme un ennemi)
#    - il a encaissé « Number Of Hits Before Dying » coups, quels qu'ils soient
#
#  Une arme « Perce-armure » (content/effects/effet_minage.gd) ignore son
#  armure : chaque coup fait plus de dégâts, donc le rocher casse plus vite,
#  surtout en fin de partie quand son armure a grimpé.
#
#  (Les ennemis lisent la même marque dans content/effects/perce_armure/vacdlt_perce_armure_behavior.gd.)
# =============================================================================

const EffetPerceArmure = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/effects/effet_minage.gd")


func take_damage(value: int, args: TakeDamageArgs) -> Array:
	if not EffetPerceArmure.coup_perce_armure(args):
		return .take_damage(value, args)

	# Le jeu réutilise parfois le même objet « args » pour plusieurs coups :
	# on retient la valeur d'origine pour la remettre juste après.
	var armure_avant = args.armor_applied
	args.armor_applied = false
	var result = .take_damage(value, args)
	args.armor_applied = armure_avant
	return result
