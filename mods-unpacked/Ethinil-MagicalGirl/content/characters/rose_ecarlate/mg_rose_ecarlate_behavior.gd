extends PlayerEffectBehavior

# =============================================================================
#  Rose Écarlate : ce qui se passe quand elle ESQUIVE un coup.
#    - Riposte écarlate : sa meilleure arme frappe aussitôt l'ennemi le
#      plus proche (un coup en plus, sans toucher à sa recharge) ;
#    - Pas de danse : +10 % de vitesse pendant 2 s (une nouvelle esquive
#      relance les 2 s, sans cumuler). Pendant ce temps, il sème quelques
#      pétales derrière lui, qui restent au sol et s'effacent doucement.
#
#  C'est un « comportement de joueur », comme la Purification du Cristal :
#  player.gd l'ajoute à la patate au début de chaque vague si
#  should_add_on_spawn() répond oui (ici : le perso a l'effet Rose Écarlate).
#
#  Comment on sait qu'elle a esquivé ? À chaque coup reçu, player.gd émet le
#  signal « took_damage » avec une case is_dodge (vrai si esquivé). On
#  s'abonne à ce signal.
# =============================================================================

const EthmgEffetRoseEcarlate = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/effects/mg_effet_rose_ecarlate.gd")
const TEX_PETALE = preload("res://mods-unpacked/Ethinil-MagicalGirl/content/projectiles/mg_petale.png")
const PETALE_INTERVALLE = 0.12   # un pétale toutes les X s...
const PETALE_DISTANCE = 14.0     # ... s'il a bougé d'au moins X px depuis le dernier
const PETALE_TENUE = 0.5         # temps où le pétale reste bien visible
const PETALE_FONDU = 0.9         # puis temps pour s'effacer

var _effet = null
var _vitesse_active: bool = false
var _compteur_petale: float = 0.0
var _dernier_petale: Vector2 = Vector2.INF

onready var _minuteur: Timer = $MinuteurVitesse


func should_add_on_spawn() -> bool:
	return _trouver_effet() != null


func _ready() -> void:
	_effet = _trouver_effet()
	if _effet == null:
		return
	_parent.connect("took_damage", self, "_sur_coup_recu")
	_minuteur.connect("timeout", self, "_fin_pas_de_danse")


# Le signal took_damage envoie 10 informations : on doit toutes les recevoir,
# même si on ne se sert que de is_dodge
func _sur_coup_recu(_unit, _value, _knockback, _is_crit, is_dodge, _is_protected, _armor, _args, _hit_type, _one_shot) -> void:
	if not is_dodge or _parent.dead:
		return
	_riposte()
	_pas_de_danse()


# --- Riposte écarlate ---------------------------------------------------------
# RIPOSTE = UN COUP DE SA MEILLEURE ARME (14/12). Au lieu d'un projectile à
# part, on fait attaquer une de ses VRAIES armes, comme si elle avait trouvé
# une cible : épée qui balaie, rose qui part avec ses épines, etc. Tout ce
# que fait l'arme (effets, perçage du couple…) marche donc tout seul.
# On est au milieu d'un coup reçu : on attaque juste après (call_deferred).
func _riposte() -> void:
	call_deferred("_riposte_differee")


func _riposte_differee() -> void:
	if _parent == null or _parent.dead:
		return
	var cible = _ennemi_le_plus_proche()
	if cible == null:
		return
	var arme = _meilleure_arme_libre()
	if arme == null:
		return
	var distance = arme.global_position.distance_to(cible.global_position)
	# Ce que fait weapon.gd quand il décide de tirer (_physics_process) :
	# une cible, l'arme tournée vers elle, « en train d'attaquer », puis shoot()
	arme._current_target = [cible, distance]
	arme.rotation = (cible.global_position - arme.global_position).angle()
	# shoot() relance la recharge de l'arme : on la remet comme avant, pour
	# que la riposte soit un coup EN PLUS et pas un coup avancé
	var recharge = arme._current_cooldown
	arme._is_shooting = true
	arme.shoot()
	arme._current_cooldown = recharge


# Sa meilleure arme : le plus haut tier, puis les plus gros dégâts. On ne
# prend que les armes qui ne sont pas déjà en pleine attaque (une arme ne
# peut faire qu'un coup à la fois).
func _meilleure_arme_libre():
	var meilleure = null
	for arme in _parent.current_weapons:
		if not is_instance_valid(arme) or arme._is_shooting:
			continue
		if meilleure == null or arme.tier > meilleure.tier \
				or (arme.tier == meilleure.tier and arme.current_stats.damage > meilleure.current_stats.damage):
			meilleure = arme
	return meilleure


func _ennemi_le_plus_proche():
	var main = Utils.get_scene_node()
	if main == null or not "_entity_spawner" in main or main._entity_spawner == null:
		return null
	var ennemis = []
	for e in main._entity_spawner.get_all_enemies(false):
		if is_instance_valid(e) and not e.dead:
			ennemis.push_back(e)
	if ennemis.empty():
		return null
	return Utils.get_nearest_no_max(ennemis, _parent.global_position)[0]


# --- Pas de danse ----------------------------------------------------------------
# TempStats = les stats temporaires du jeu (remises à zéro en fin de vague).
# On ajoute le bonus une seule fois, et chaque esquive relance le minuteur.
func _pas_de_danse() -> void:
	if not _vitesse_active:
		TempStats.add_stat(Keys.stat_speed_hash, _effet.vitesse_bonus, _player_index)
		_vitesse_active = true
	_minuteur.start(_effet.vitesse_duree)


# Les pétales : tant que Pas de danse est actif, on en pose un de temps en
# temps à ses pieds (seulement s'il bouge, sinon ils s'empileraient).
func _physics_process(delta: float) -> void:
	if not _vitesse_active or _parent == null or _parent.dead:
		return
	_compteur_petale += delta
	if _compteur_petale < PETALE_INTERVALLE:
		return
	_compteur_petale = 0.0
	var pos = _parent.global_position
	if _dernier_petale != Vector2.INF and pos.distance_to(_dernier_petale) < PETALE_DISTANCE:
		return
	_dernier_petale = pos
	_poser_petale(pos + Vector2(rand_range(-10, 10), rand_range(-6, 6)))


func _poser_petale(pos: Vector2) -> void:
	var main = Utils.get_scene_node()
	if main == null:
		return
	# Rangé dans « FirePuddles » de main.tscn, là où le jeu met ses flaques de
	# feu : au-dessus du sol, en dessous des personnages et des ennemis.
	var conteneur = main.get_node_or_null("FirePuddles")
	if conteneur == null:
		conteneur = main
	var p = Sprite.new()
	p.texture = TEX_PETALE
	p.global_position = pos
	p.rotation = rand_range(0, TAU)
	var taille = rand_range(0.8, 1.1)
	p.scale = Vector2(taille, taille)
	conteneur.add_child(p)
	p.global_position = pos
	# Le fondu : reste visible PETALE_TENUE s, puis s'efface en PETALE_FONDU s.
	# Le Tween est rangé DANS le pétale : s'il disparaît, le Tween aussi.
	var t = Tween.new()
	p.add_child(t)
	t.interpolate_property(p, "modulate:a", 1.0, 0.0, PETALE_FONDU,
		Tween.TRANS_QUAD, Tween.EASE_IN, PETALE_TENUE)
	t.connect("tween_all_completed", p, "queue_free")
	t.start()


func _fin_pas_de_danse() -> void:
	if _vitesse_active:
		TempStats.remove_stat(Keys.stat_speed_hash, _effet.vitesse_bonus, _player_index)
		_vitesse_active = false


# Si la vague se termine pendant le bonus, le jeu remet TempStats à zéro tout
# seul ; la patate (et ce nœud) est détruite : le minuteur ne sonnera jamais.
func on_death(_die_args) -> void:
	_minuteur.stop()


func _trouver_effet():
	if _player_index < 0:
		return null
	var perso = RunData.get_player_character(_player_index)
	if perso == null:
		return null
	for effet in perso.effects:
		if effet is EthmgEffetRoseEcarlate:
			return effet
	return null
