extends NullEffect

# =============================================================================
#  Effet « Bannir » (bibliothèque Transformations) : retire des armes de ce
#  que le jeu propose à ce personnage (boutique, caisses, armes données en
#  cours de partie). N'affiche rien dans la description.
#
#  Pourquoi ? Le jeu sait déjà bannir des OBJETS (case « Banned Items » de la
#  fiche du personnage), mais pas des ARMES. Exemple : le Loup-garou bannit
#  les armes qui se cassent (la Brique) : une arme qui disparaît en pleine
#  forme dérangerait la fusion des armes.
#
#  Le tri est fait par l'extension de item_service.gd (update_pools).
# =============================================================================

# Armes bannies, par leur « weapon_id » (ex. "weapon_brick" : tous ses rangs)
export(Array, String) var banned_weapons = []
# Armes bannies si elles ont un effet avec l'une de ces clés (« key »).
# "break_on_hit" = toutes les armes qui se cassent, même celles d'autres mods.
export(Array, String) var banned_effect_keys = []
# Liste blanche : si elle n'est pas vide, SEULES les armes qui ont au moins
# une de ces classes restent (ex. ["set_unarmed"] = Mains nues seulement).
# Les ids des classes du jeu : set_unarmed, set_blade, set_blunt, set_gun…
export(Array, String) var allowed_classes = []


static func get_id() -> String:
	return "ethtr_bannir"


# Rien dans la description du personnage
func get_text(_player_index: int, _colored: bool = true) -> String:
	return ""


# Cette arme (WeaponData) est-elle bannie ?
func bannit(arme) -> bool:
	if not "weapon_id" in arme:
		return false
	if arme.weapon_id in banned_weapons:
		return true
	for effet in arme.effects:
		if effet.key in banned_effect_keys:
			return true
	if not allowed_classes.empty():
		for classe in arme.sets:
			if classe.my_id in allowed_classes:
				return false
		return true
	return false
