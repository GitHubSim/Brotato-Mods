extends "res://entities/units/player/player.gd"

# =============================================================================
#  Le joueur, quand il joue le Berserker.
#
#  INSATIABLE : hors rage, son vol de vie (au toucher) ne fait RIEN : ni
#  soin, ni âme. Les âmes viennent des ennemis TUÉS par sa hache-démon
#  (content/weapons/soulreaver/ethbk_soulreaver.gd).
#
#  SOIF DE SANG : pendant la rage (le palier « rage » de Transformations),
#  le vol de vie redevient normal : il soigne, avec la règle du jeu.
#
#  APAISÉE : au stade 5, la malédiction est levée : le vol de vie est
#  normal tout le temps.
#
#  Remise à zéro des âmes : le joueur est recréé à chaque vague ; à la
#  vague 1 (nouvelle partie ou « Recommencer »), on repart à 0 âme.
#
#  DETTE DE SANG (28/11, à tester) : un coup qui devrait le tuer (stades
#  1-4) est absorbé par la hache-démon. Le jeu a déjà une « porte » pour ça :
#  absorb_lethal_damage_with_materials(), appelée par take_damage() quand
#  les PV tombent à 0 (elle sert au perso qui encaisse avec ses matériaux).
#  Si elle répond true, le joueur ne meurt pas. On s'y branche :
#  - take_damage() : on note les PV AVANT le coup ;
#  - absorb_lethal_damage_with_materials() : on remet ces PV, et le surplus
#    (au moins 1) devient une dette, ajoutée à la morsure de fin de vague
#    (content/ethbk_evolution.gd, extensions/main.gd).
#
#  LA RAGE, CYCLONE DE MORT : pendant la rage, le joueur PERD LE CONTRÔLE.
#  - Le jeu demande à chaque image « où veut-il aller ? » à get_movement()
#    (unit.gd, qui interroge la manette / le clavier). On la remplace : en
#    rage, c'est nous qui décidons. Il fonce vers le plus gros paquet
#    d'ennemis proche (le « cœur de la mêlée »).
#  - Le tourbillon (toupie + tornade) : content/rage/ethbk_tourbillon.gd,
#    créé au début de la rage, supprimé à la fin.
#  - La hache-démon tourne autour de lui : content/weapons/soulreaver/
#    ethbk_soulreaver.gd.
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")
const ETHBK_EVOLUTION = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_evolution.gd")
const ETHBK_TOURBILLON = preload("res://mods-unpacked/Ethinil-Berserker/content/rage/ethbk_tourbillon.gd")

# Le choix de la cible est refait toutes les ETHBK_RECIBLAGE secondes (pas à
# chaque image : chercher dans tous les ennemis coûte un peu)
const ETHBK_RECIBLAGE = 0.25
# Il regarde les ETHBK_CANDIDATS ennemis les plus proches, et pour chacun
# compte ses voisins à moins de ETHBK_RAYON_PAQUET px
const ETHBK_CANDIDATS = 24
const ETHBK_RAYON_PAQUET = 160.0
# Virage : 0 = ne tourne jamais, 1 = change de direction d'un coup
const ETHBK_VIRAGE = 0.12

var ethbk_en_rage = false
var ethbk_tourbillon = null
var ethbk_direction = Vector2.ZERO
var ethbk_cible = null           # Vector2 ou null (aucun ennemi)
var ethbk_reciblage = 0.0


# Godot 3 : le _ready du jeu est appelé d'abord, puis le nôtre (pas de « . »)
func _ready() -> void:
	# Lot B : pour tout porteur de la hache-démon (quête), pas seulement le
	# Berserker
	if RunData.current_wave == 1 and ETHBK_EVOLUTION.hache(player_index) != null:
		ETHBK_EVOLUTION.remettre_ames_a_zero(player_index)
	# Nouvelle vague : la dette de la vague d'avant a été payée par la morsure
	if ETHBK_EVOLUTION.hache(player_index) != null:
		ETHBK_EVOLUTION.remettre_dette_a_zero(player_index)


# ------------------------------------------------------- DETTE DE SANG ---

const ETHBK_COULEUR_DETTE = Color(0.85, 0.06, 0.12)
var ethbk_pv_avant_coup = 0


# Fonction ORDINAIRE : on note les PV, puis la version du jeu (avec le point)
func take_damage(value: int, args: TakeDamageArgs) -> Array:
	ethbk_pv_avant_coup = current_stats.health
	return .take_damage(value, args)


func absorb_lethal_damage_with_materials(overflow: int) -> bool:
	# D'abord la règle du jeu (le perso qui encaisse avec ses matériaux)
	if .absorb_lethal_damage_with_materials(overflow):
		return true
	# Tout porteur de la hache-démon (futur mod de quêtes)
	if ETHBK_EVOLUTION.hache(player_index) == null:
		return false
	# Apaisée (stade 5) : plus de morsure, donc plus de dette : mort normale
	if ETHBK_EVOLUTION.etat(player_index).dernier:
		return false
	# Ex. 7 PV, coup de 15 : dette 8. 1 PV, coup de 1 : dette 1.
	var due = int(max(1, overflow))
	ETHBK_EVOLUTION.ajouter_dette(player_index, due)
	current_stats.health = int(max(1, ethbk_pv_avant_coup))
	emit_signal("health_updated", self, current_stats.health, max_stats.health)
	ethbk_montrer_dette(due)
	return true


# « -8 » rouge sang qui monte au-dessus de la patate et s'efface : ce que la
# hache-démon prendra à la fin de la vague. Un Tween (nœud) fait l'animation.
func ethbk_montrer_dette(due: int) -> void:
	var texte = Label.new()
	texte.text = "-%d" % due
	texte.add_color_override("font_color", ETHBK_COULEUR_DETTE)
	texte.add_color_override("font_outline_modulate", Color.black)
	var scene = get_tree().current_scene
	if scene != null and "_players_ui" in scene and player_index < scene._players_ui.size():
		var police = scene._players_ui[player_index].life_label.get_font("font")
		if police != null:
			texte.add_font_override("font", police)
	add_child(texte)
	texte.rect_size = texte.get_minimum_size()
	var depart = Vector2(-texte.rect_size.x / 2.0, -90.0)
	texte.rect_position = depart
	var tween = Tween.new()
	texte.add_child(tween)
	tween.interpolate_property(texte, "rect_position", depart, depart + Vector2(0, -40), 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	tween.interpolate_property(texte, "modulate:a", 1.0, 0.0, 1.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	tween.connect("tween_all_completed", texte, "queue_free")
	tween.start()


# 28/11 : INSATIABLE tout le temps, rage comprise (« Soif de sang » retirée),
# et pour TOUT porteur de la hache-démon (futur mod de quêtes) : tant qu'elle
# est maudite, votre Vol de vie ne vous soigne pas.
func on_lifesteal_effect(value: int) -> void:
	if ETHBK_EVOLUTION.hache(player_index) == null or ETHBK_EVOLUTION.etat(player_index).dernier:
		# Pas de hache-démon, ou hache apaisée : le vol de vie du jeu
		.on_lifesteal_effect(value)


# ---------------------------------------------------------------- LA RAGE ---

# Godot 3 : comme _ready, le _process du jeu est appelé aussi (pas de « . »)
func _process(delta: float) -> void:
	if not ETHBK_COMMUN.est_berserker(player_index) or dead:
		ethbk_finir_rage()
		return
	var rage = ETHBK_COMMUN.en_rage(self, player_index)
	if rage and not ethbk_en_rage:
		ethbk_en_rage = true
		ethbk_reciblage = 0.0
		ethbk_tourbillon = ETHBK_TOURBILLON.new()
		ethbk_tourbillon.init(self)
		# En DERNIER enfant : il passe après l'AnimationPlayer (voir le fichier)
		add_child(ethbk_tourbillon)
	elif not rage and ethbk_en_rage:
		ethbk_finir_rage()
	ethbk_teinte_fatigue(delta)
	if ethbk_en_rage:
		ethbk_reciblage -= delta
		if ethbk_reciblage <= 0.0:
			ethbk_reciblage = ETHBK_RECIBLAGE
			ethbk_cible = ethbk_choisir_cible()


# FATIGUE (28/11) : la patate devient grise pendant la fatigue (fondu doux à
# l'entrée et à la sortie). On teinte seulement le corps ($Animation/Sprite,
# _animation_node du jeu), pas les armes.
const ETHBK_GRIS_FATIGUE = Color(0.55, 0.55, 0.6)
const ETHBK_VITESSE_TEINTE = 4.0
var ethbk_teinte = 0.0   # 0 = normal, 1 = tout gris

func ethbk_teinte_fatigue(delta: float) -> void:
	if _animation_node == null:
		return
	var vise = 1.0 if ETHBK_COMMUN.en_fatigue(self, player_index) else 0.0
	if is_equal_approx(vise, ethbk_teinte) and vise == 0.0:
		return
	ethbk_teinte = move_toward(ethbk_teinte, vise, delta * ETHBK_VITESSE_TEINTE)
	_animation_node.self_modulate = Color.white.linear_interpolate(ETHBK_GRIS_FATIGUE, ethbk_teinte)


func ethbk_finir_rage() -> void:
	ethbk_en_rage = false
	ethbk_direction = Vector2.ZERO
	if ethbk_tourbillon != null and is_instance_valid(ethbk_tourbillon):
		ethbk_tourbillon.queue_free()
	ethbk_tourbillon = null


# Le jeu demande la direction voulue (unit.gd, à chaque image physique)
func get_movement() -> Vector2:
	if not ethbk_en_rage:
		return .get_movement()
	var voulue = Vector2.ZERO
	if ethbk_cible != null:
		var vers = ethbk_cible - global_position
		if vers.length() > 12.0:
			voulue = vers.normalized()
	# Il ne change pas de direction d'un coup : il tourne un peu à chaque image
	ethbk_direction = ethbk_direction.linear_interpolate(voulue, ETHBK_VIRAGE)
	return ethbk_direction


# Le « cœur de la mêlée » : parmi les ennemis les plus proches, celui qui a
# le plus de voisins, un peu pénalisé s'il est loin
func ethbk_choisir_cible():
	var main = get_tree().current_scene
	if main == null or not ("_entity_spawner" in main) or main._entity_spawner == null:
		return null
	var proches = []
	for e in main._entity_spawner.get_all_enemies(false):
		if is_instance_valid(e) and not e.dead:
			proches.append({"e": e, "d": global_position.distance_squared_to(e.global_position)})
	if proches.empty():
		return null
	proches.sort_custom(self, "ethbk_plus_proche")
	proches.resize(int(min(proches.size(), ETHBK_CANDIDATS)))
	var meilleur = null
	var meilleur_score = -1.0
	var r2 = ETHBK_RAYON_PAQUET * ETHBK_RAYON_PAQUET
	for a in proches:
		var voisins = 0
		for b in proches:
			if a.e.global_position.distance_squared_to(b.e.global_position) <= r2:
				voisins += 1
		var score = voisins / (1.0 + sqrt(a.d) / 400.0)
		if score > meilleur_score:
			meilleur_score = score
			meilleur = a.e
	return meilleur.global_position if meilleur != null else null


func ethbk_plus_proche(a, b) -> bool:
	return a.d < b.d
