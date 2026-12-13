extends "res://items/global/inventory_element.gd"

# =============================================================================
#  Case d'inventaire (boutique, menu pause, fin de partie…).
#
#  La Faucheuse d'âmes au stade 5 (apaisée, plus maudite) a un fond DORÉ
#  animé (dégradé + reflet, content/ui/ethbk_fond_dore.tres, réglable dans
#  l'Inspecteur). Du stade 1 au 4, elle est maudite : le jeu affiche tout
#  seul son effet maudit, comme pour toute arme maudite.
#  Seulement pour notre hache : les autres objets ne changent pas.
# =============================================================================

const ETHBK_ID_HACHE = "weapon_ethbk_soulreaver"
const ETHBK_FOND_DORE = preload("res://mods-unpacked/Ethinil-Berserker/content/ui/ethbk_fond_dore.gd")


# Appelée par le jeu (aussi depuis set_element) : on repasse après lui
func update_background_color(p_color: int = -1) -> void:
	.update_background_color(p_color)
	if ethbk_est_hache_apaisee(item):
		ethbk_fond_dore()
	else:
		ETHBK_FOND_DORE.retirer(self)


static func ethbk_est_hache_apaisee(data) -> bool:
	return data is WeaponData and data.weapon_id == ETHBK_ID_HACHE and data.my_id == ETHBK_ID_HACHE + "_5"


func ethbk_fond_dore() -> void:
	# Le fond du jeu devient transparent : c'est le shader qui dessine l'or
	var style = get_stylebox("normal").duplicate()
	if style is StyleBoxFlat:
		style.bg_color.a = 0.0
		add_stylebox_override("normal", style)
	ETHBK_FOND_DORE.poser(self)
