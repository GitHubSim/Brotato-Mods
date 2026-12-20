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
# Armes bannies si elles ont l'une de ces classes (ex. ["set_ethereal"] =
# toutes les armes Éthérées, même celles d'autres mods)
export(Array, String) var banned_classes = []
# Liste blanche : si elle n'est pas vide, SEULES les armes qui ont au moins
# une de ces classes restent (ex. ["set_unarmed"] = Mains nues seulement).
# Les ids des classes du jeu : set_unarmed, set_blade, set_blunt, set_gun…
export(Array, String) var allowed_classes = []
# Armes bannies si leur scène utilise l'un de ces scripts (nom du fichier).
# "animated_hitbox_shooting_behavior.gd" = les armes dont la zone de frappe
# suit une animation (Fléau, Fouet), et toutes celles qui en héritent,
# même celles d'autres mods.
export(Array, String) var banned_behaviors = []

# Réponse déjà calculée pour chaque arme (lire une scène coûte un peu)
var _ethtr_cache_comportements = {}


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
	for classe in arme.sets:
		if classe.my_id in banned_classes:
			return true
	if not banned_behaviors.empty() and _ethtr_utilise_comportement(arme):
		return true
	if not allowed_classes.empty():
		for classe in arme.sets:
			if classe.my_id in allowed_classes:
				return false
		return true
	return false


# La scène de l'arme utilise-t-elle un des scripts bannis ?
func _ethtr_utilise_comportement(arme) -> bool:
	if _ethtr_cache_comportements.has(arme.my_id):
		return _ethtr_cache_comportements[arme.my_id]
	var resultat = false
	if "scene" in arme and arme.scene != null:
		resultat = _ethtr_scene_utilise(arme.scene)
	_ethtr_cache_comportements[arme.my_id] = resultat
	return resultat


# On lit la scène SANS la créer : son « état » (SceneState) liste chaque
# nœud et ses propriétés, comme le fichier .tscn.
func _ethtr_scene_utilise(scene: PackedScene) -> bool:
	var etat: SceneState = scene.get_state()
	for n in etat.get_node_count():
		# Un nœud qui est lui-même une scène instanciée : on regarde dedans
		var sous_scene = etat.get_node_instance(n)
		if sous_scene != null and _ethtr_scene_utilise(sous_scene):
			return true
		for p in etat.get_node_property_count(n):
			if etat.get_node_property_name(n, p) != "script":
				continue
			# On remonte la chaîne « extends » : flail.gd, puis son parent…
			var script = etat.get_node_property_value(n, p)
			while script != null:
				if script.resource_path.get_file() in banned_behaviors:
					return true
				script = script.get_base_script()
	return false
