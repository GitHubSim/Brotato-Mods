extends "res://mods-unpacked/Ethinil-Transformations/content/formes/ethtr_forme.gd"

# =============================================================================
#  Effet de forme « Fusion d'armes » : pendant la forme, des armes de la
#  patate fusionnent en une ou plusieurs armes « modèles » (mêlée OU distance).
#
#  Réglages (Inspecteur) :
#    Armes   : les armes modèles (fiches WeaponData .tres), une par groupe.
#              Une arme modèle à distance donne une arme fusionnée à distance.
#    Groupes : pour chaque arme modèle, QUELLES armes elle absorbe. Critères
#              (séparés par « ; » = il faut tous les remplir) :
#                "1,2,3"          les slots 1, 2 et 3 (1 = 1re arme achetée)
#                "*"              toutes
#                "melee"          les armes de mêlée
#                "distance"       les armes à distance
#                "classe:set_precise"  les armes d'une classe (id du jeu :
#                                 set_blade, set_blunt, set_precise, set_unarmed…)
#                "modele"         n'absorbe rien : ajoute l'arme modèle telle
#                                 quelle pendant la forme
#              Exemples :
#                Loup-garou : ["4,5,6", "1,2,3"]  -> 2 griffes
#                Une seule méga-arme : ["*"]
#                Tireur : ["distance"] + Garder Non Absorbees -> toutes les
#                         armes à distance en 1 méga-arme, la mêlée reste
#                Super guerrier : ["modele"] + Garder Non Absorbees -> une
#                         arme en plus pendant la forme
#              Une arme déjà absorbée par un groupe ne l'est pas par les
#              suivants. Un groupe qui ne trouve aucune arme = pas d'arme.
#    Garder Non Absorbees : les armes qu'aucun groupe n'a prises restent
#              équipées (sinon elles sont rangées pendant la forme).
#    Ordre : le jeu place N armes à ses emplacements « N armes » ; avec 2,
#            la 1re va à droite (+40, +20), la 2e à gauche (-40, +20).
#    Règles : comment chaque stat est combinée (Somme / Meilleure / Moyenne /
#             Modèle = garder celle de l'arme modèle).
#    Puissance : multiplie les dégâts fusionnés (100 = tels quels).
#
#  Ce qui est fusionné : les DONNÉES des armes (stats, effets, classes). Un
#  comportement écrit dans le script propre d'une arme ne passe pas.
#  Les armes d'origine ne sont pas détruites : elles sont rangées (retirées de
#  la scène) pendant la forme, puis remises exactement à leur place.
# =============================================================================

const SOMME = 0
const MEILLEURE = 1
const MOYENNE = 2
const MODELE = 3
const DEGRESSIVE = 4

export(Array, Resource) var weapons = []
export(Array, String) var groups = ["*"]
export(bool) var keep_unabsorbed = false
# true = en boutique, la bulle d'une arme propose « Échanger » : on choisit
# une 2e arme et elles échangent leur place dans la liste. Comme les groupes
# se lisent par slots (« 1,2,3 »…), le joueur décide ainsi quelle arme va
# dans quelle arme fusionnée. Voir content/ethtr_echange_armes.gd.
export(bool) var allow_weapon_swap = false
export(float) var power = 100.0

# Toutes les armes
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var damage_rule = SOMME
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var scaling_rule = SOMME
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var attack_speed_rule = MEILLEURE
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var crit_chance_rule = MEILLEURE
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var crit_damage_rule = MEILLEURE
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var range_rule = MEILLEURE
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var lifesteal_rule = SOMME
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var knockback_rule = SOMME
# Règle « Dégressive » : la meilleure valeur compte pour Taux, la 2e pour
# Taux², la 3e pour Taux³… Avec 0,5 : 1 Main (recul 30) = 15 ; 3 Mains =
# 15 + 7,5 + 3,75 = 26. Empiler reste utile sans jamais exploser.
# (Pour la vitesse, où « le plus petit est le meilleur », elle vaut Meilleure.)
export(float, 0.0, 1.0) var diminishing_rate = 0.5
# Armes à distance (si l'arme modèle tire des projectiles)
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var projectiles_rule = SOMME
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var piercing_rule = SOMME
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var bounce_rule = SOMME
export(int, "Sum", "Best", "Average", "Model", "Diminishing") var projectile_speed_rule = MEILLEURE

# Garder les effets des armes absorbées (brûlure, explosion, projectiles…)
export(bool) var keep_effects = true
# … sauf ceux-ci (« key » de l'effet). "break_on_hit" = l'arme se casse
# (la Brique) : une arme fusionnée qui se casse ferait supprimer par le jeu
# une VRAIE arme de l'inventaire.
export(Array, String) var excluded_effect_keys = ["break_on_hit"]

# Pendant la forme, l'inventaire (menu pause) montre les armes fusionnées à
# la place des armes d'origine : on y voit leurs stats cumulées.
# Conséquence : pendant la forme, ce que le jeu calcule « par arme » voit
# les armes fusionnées (nombre d'armes, dégâts infligés par arme…).
export(bool) var show_in_inventory = true
# Les classes (mots-clés) de l'arme fusionnée : les bonus de classe (ex.
# +X % vitesse pour les Lames) s'appliquent à elle. On additionne, sans
# doublon, dans cet ordre :
#   Garder Classes Modele : les classes de l'arme modèle (sa fiche .tres)
#   Classes Choisies      : des classes imposées (glisser les .tres de
#                           classe du jeu, ex. items/sets/blade/blade_set_data.tres)
#   Absorber Classes      : celles des armes absorbées
# Pas de limite imposée par le jeu : au-delà de 3 classes, le panneau de
# survol devient un tableau compact (extensions/synergy_container.gd).
export(bool) var keep_model_classes = false
export(Array, Resource) var chosen_classes = []
export(bool) var absorb_classes = true
# Nombre maximum de classes (0 = pas de limite). Celles du modèle et les
# classes choisies passent d'abord ; les places restantes vont aux classes
# les plus représentées parmi les armes absorbées.
export(int, 0, 100) var max_classes = 0

# Nom du « post-it » rangé sur le joueur pendant la forme
const META = "ethtr_fusion"


func appliquer(player_index: int, joueur) -> void:
	if joueur == null or not is_instance_valid(joueur) or joueur.has_meta(META):
		return
	var donnees = RunData.get_player_weapons(player_index)   # WeaponData, dans l'ordre des slots
	var originales = joueur.current_weapons.duplicate()
	var conteneur = joueur._weapons_container

	# 1. Qui va dans quel groupe ?
	var libres = []          # slots pas encore absorbés
	for k in donnees.size():
		libres.append(k)
	var plan = []            # [modèle, [slots]] par arme à créer
	for g in min(weapons.size(), groups.size()):
		var modele = weapons[g]
		if modele == null:
			continue
		var texte = groups[g].strip_edges()
		if texte == "modele":
			plan.append([modele, []])
			continue
		var slots = []
		for k in libres:
			if donnees[k] != null and _correspond(texte, k, donnees[k]):
				slots.append(k)
		if slots.empty():
			continue
		for k in slots:
			libres.erase(k)
		plan.append([modele, slots])

	# 2. On range les armes absorbées (ou toutes, si on ne garde pas les
	#    autres) : retirées de la scène, mais gardées pour plus tard.
	var rangees = []
	var positions = {}       # arme -> son weapon_pos d'origine
	for arme in originales:
		if not is_instance_valid(arme):
			continue
		positions[arme] = arme.weapon_pos
		var gardee = keep_unabsorbed and libres.has(arme.weapon_pos)
		if not gardee and arme.get_parent() == conteneur:
			_finir_attaque(arme)
			conteneur.remove_child(arme)
			joueur.current_weapons.erase(arme)
			rangees.append(arme)

	# 3. On crée les armes fusionnées
	var creees = []
	for p in plan:
		var modele = p[0]
		var slots = p[1]
		var fiche = modele
		var position = 0
		if not slots.empty():
			var sources = []
			for k in slots:
				sources.append(donnees[k])
			fiche = _fusionner(modele, sources)
			position = slots[0]
		# add_weapon : la fonction du jeu qui crée une arme sur la patate
		joueur.add_weapon(fiche, position)
		var instance = joueur.current_weapons.back()
		instance.set_meta(META, true)
		instance.set_meta(META + "_fiche", fiche)
		creees.append(instance)

	# 4. L'inventaire : la liste d'armes de RunData (celle que lit le menu)
	#    devient celle des armes portées pendant la forme. Le jeu retrouve la
	#    fiche d'une arme par son numéro (weapon_pos) : on les renumérote.
	var liste_origine = null
	if show_in_inventory:
		liste_origine = donnees
		var nouvelle = []
		for instance in joueur.current_weapons:
			if instance.has_meta(META + "_fiche"):
				nouvelle.append(instance.get_meta(META + "_fiche"))
			else:
				nouvelle.append(donnees[positions[instance]])
			instance.weapon_pos = nouvelle.size() - 1
		var ref = RunData.get_player_weapons_ref(player_index)
		ref.clear()
		ref.append_array(nouvelle)

	joueur.set_meta(META, {"rangees": rangees, "creees": creees, "ordre": originales,
		"positions": positions, "liste": liste_origine})


func retirer(player_index: int, joueur) -> void:
	if joueur == null or not is_instance_valid(joueur) or not joueur.has_meta(META):
		return
	var m = joueur.get_meta(META)
	joueur.remove_meta(META)

	# L'inventaire retrouve ses vraies armes, et chaque arme son numéro
	if m.liste != null:
		var ref = RunData.get_player_weapons_ref(player_index)
		ref.clear()
		ref.append_array(m.liste)
	for arme in m.positions:
		if is_instance_valid(arme):
			arme.weapon_pos = m.positions[arme]

	for instance in m.creees:
		if is_instance_valid(instance):
			joueur.current_weapons.erase(instance)
			instance.queue_free()

	# La patate est-elle encore dans la scène ? (sinon on quitte la vague)
	var dans_la_scene = joueur.is_inside_tree() and not joueur.is_queued_for_deletion()
	for arme in m.rangees:
		if not is_instance_valid(arme):
			continue
		if dans_la_scene:
			joueur._weapons_container.add_child(arme)
		else:
			# Rangée hors de la scène : personne d'autre ne la libérera
			arme.free()
	if dans_la_scene:
		# On remet la liste dans l'ordre d'avant la forme
		var ordre = []
		for arme in m.ordre:
			if is_instance_valid(arme) and arme.is_inside_tree():
				ordre.append(arme)
		joueur.current_weapons.clear()
		joueur.current_weapons.append_array(ordre)
		joueur._weapons_container.update_weapons_positions(joueur.current_weapons)


# Le slot k (fiche « donnee ») remplit-il tous les critères du texte ?
static func _correspond(texte: String, k: int, donnee) -> bool:
	for critere in texte.split(";", false):
		critere = critere.strip_edges()
		if critere == "" or critere == "*":
			continue
		if critere == "melee":
			if donnee.type != 0:   # 0 = MELEE, 1 = RANGED (weapon_data.gd)
				return false
		elif critere == "distance":
			if donnee.type != 1:
				return false
		elif critere.begins_with("classe:"):
			var id = critere.substr(7).strip_edges()
			var trouve = false
			for c in donnee.sets:
				if c != null and c.my_id == id:
					trouve = true
			if not trouve:
				return false
		else:
			# Liste de slots : "1,2,3"
			var dedans = false
			for morceau in critere.split(",", false):
				if int(morceau.strip_edges()) - 1 == k:
					dedans = true
			if not dedans:
				return false
	return true


# Crée la fiche de l'arme fusionnée à partir du modèle et des armes absorbées
func _fusionner(modele, sources: Array):
	var fiche = modele.duplicate()
	var stats = modele.stats.duplicate()
	var liste = []
	for s in sources:
		liste.append(s.stats)

	stats.damage = int(round(_combiner(damage_rule, liste, "damage", modele.stats, false, diminishing_rate) * power / 100.0))
	# Vitesse : un cooldown PLUS PETIT est meilleur
	stats.cooldown = int(round(_combiner(attack_speed_rule, liste, "cooldown", modele.stats, true, diminishing_rate)))
	stats.crit_chance = _combiner(crit_chance_rule, liste, "crit_chance", modele.stats, false, diminishing_rate)
	stats.crit_damage = _combiner(crit_damage_rule, liste, "crit_damage", modele.stats, false, diminishing_rate)
	stats.max_range = int(round(_combiner(range_rule, liste, "max_range", modele.stats, false, diminishing_rate)))
	stats.lifesteal = _combiner(lifesteal_rule, liste, "lifesteal", modele.stats, false, diminishing_rate)
	stats.knockback = int(round(_combiner(knockback_rule, liste, "knockback", modele.stats, false, diminishing_rate)))
	stats.scaling_stats = _combiner_scaling(scaling_rule, liste, modele.stats, diminishing_rate)
	# Stats de projectiles : seulement si l'arme modèle tire
	if "nb_projectiles" in stats:
		stats.nb_projectiles = int(round(_combiner(projectiles_rule, liste, "nb_projectiles", modele.stats, false, diminishing_rate)))
		stats.piercing = int(round(_combiner(piercing_rule, liste, "piercing", modele.stats, false, diminishing_rate)))
		stats.bounce = int(round(_combiner(bounce_rule, liste, "bounce", modele.stats, false, diminishing_rate)))
		stats.projectile_speed = int(round(_combiner(projectile_speed_rule, liste, "projectile_speed", modele.stats, false, diminishing_rate)))
	fiche.stats = stats

	# De NOUVEAUX tableaux : duplicate() partage les tableaux du modèle
	var effets = []
	if keep_effects:
		for s in sources:
			for e in s.effects:
				if not e.key in excluded_effect_keys:
					effets.append(e)
	fiche.effects = effets

	# 1. Les classes imposées : celles du modèle, puis les choisies
	var classes = []
	var imposees = []
	if keep_model_classes:
		imposees.append_array(modele.sets)
	imposees.append_array(chosen_classes)
	for c in imposees:
		if c != null and not classes.has(c):
			classes.append(c)

	# 2. Les classes absorbées, de la plus représentée à la moins
	#    représentée (à égalité : l'ordre des emplacements)
	if absorb_classes:
		var candidates = []
		var nombres = []
		for s in sources:
			for c in s.sets:
				if c == null or classes.has(c):
					continue
				var k = candidates.find(c)
				if k == -1:
					candidates.append(c)
					nombres.append(1)
				else:
					nombres[k] += 1
		while not candidates.empty():
			var meilleur = 0
			for k in candidates.size():
				if nombres[k] > nombres[meilleur]:
					meilleur = k
			classes.append(candidates[meilleur])
			candidates.remove(meilleur)
			nombres.remove(meilleur)

	# 3. La limite
	if max_classes > 0 and classes.size() > max_classes:
		classes.resize(max_classes)
	fiche.sets = classes

	# Le meilleur tier des armes absorbées (couleur du contour, etc.)
	var tier = 0
	for s in sources:
		tier = max(tier, s.tier)
	fiche.tier = tier
	return fiche


# Combine un champ de stats. Les armes qui n'ont pas ce champ (une arme de
# mêlée n'a pas de « nb_projectiles ») sont ignorées ; si aucune ne l'a, on
# garde la valeur du modèle.
static func _combiner(regle: int, liste: Array, champ: String, modele, plus_petit_meilleur: bool, taux: float = 0.5) -> float:
	var valeurs = []
	for s in liste:
		if champ in s:
			valeurs.append(float(s.get(champ)))
	if regle == MODELE or valeurs.empty():
		return float(modele.get(champ))
	if regle == DEGRESSIVE and plus_petit_meilleur:
		regle = MEILLEURE
	var total = 0.0
	var meilleur = valeurs[0]
	for v in valeurs:
		total += v
		if plus_petit_meilleur:
			meilleur = min(meilleur, v)
		else:
			meilleur = max(meilleur, v)
	match regle:
		SOMME:
			return total
		MEILLEURE:
			return meilleur
		DEGRESSIVE:
			return _degressif(valeurs, taux)
	return total / valeurs.size()  # MOYENNE


# La meilleure valeur × taux, la 2e × taux², la 3e × taux³…
static func _degressif(valeurs: Array, taux: float) -> float:
	var triees = valeurs.duplicate()
	triees.sort()
	triees.invert()   # de la plus grande à la plus petite
	var resultat = 0.0
	var poids = taux
	for v in triees:
		resultat += v * poids
		poids *= taux
	return resultat


# scaling_stats = [["stat_melee_damage", 1.0], ["stat_attack_speed", 0.15], …]
static func _combiner_scaling(regle: int, liste: Array, modele, taux: float = 0.5) -> Array:
	if regle == MODELE or liste.empty():
		return modele.scaling_stats.duplicate(true)
	var par_stat = {}   # stat -> [total, meilleur, [toutes les valeurs]]
	for s in liste:
		for paire in s.scaling_stats:
			var nom = paire[0]
			var coef = float(paire[1])
			if not par_stat.has(nom):
				par_stat[nom] = [0.0, coef, []]
			par_stat[nom][0] += coef
			par_stat[nom][1] = max(par_stat[nom][1], coef)
			par_stat[nom][2].append(coef)
	var resultat = []
	for nom in par_stat:
		var v = par_stat[nom]
		var coef = v[0]
		if regle == MEILLEURE:
			coef = v[1]
		elif regle == MOYENNE:
			coef = v[0] / liste.size()
		elif regle == DEGRESSIVE:
			coef = _degressif(v[2], taux)
		resultat.append([nom, coef])
	return resultat


# Une arme rangée en plein coup resterait figée dans sa pose (son animation
# ne tourne plus hors de la scène) : on fait avancer son attaque jusqu'au
# bout, étape par étape, comme si elle s'était jouée en accéléré.
# L'attaque du jeu (melee_weapon_shooting_behavior.gd) est une suite
# d'étapes : « anime avec le Tween, attend tween_all_completed, étape
# suivante… », et la dernière remet l'arme au repos (set_shooting(false)).
static func _finir_attaque(arme) -> void:
	if not "_is_shooting" in arme or not "tween" in arme or arme.tween == null:
		return
	var garde = 0
	while arme._is_shooting and garde < 10:
		# seek : applique tout de suite la fin de l'étape en cours
		arme.tween.seek(1000.0)
		arme.tween.remove_all()
		# … puis on annonce « étape finie » : l'attaque passe à la suivante
		arme.tween.emit_signal("tween_all_completed")
		garde += 1
