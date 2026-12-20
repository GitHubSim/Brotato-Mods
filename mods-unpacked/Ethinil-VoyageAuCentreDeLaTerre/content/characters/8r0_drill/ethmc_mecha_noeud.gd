extends Node2D

# =============================================================================
#  Le MECHA en combat : un nœud posé sur le joueur (8R0-DR1LL uniquement), à
#  chaque vague. Il regarde le stade (ethmc_stades.gd) et habille le joueur :
#   - pilote (stade 0) : rien ne change, c'est la patate normale ;
#   - MK1 à MK4 : on cache la patate, ses pieds et les apparences des objets,
#     on affiche le CORPS du MK et son CANON (une image à part, qui tourne
#     vers la cible autour de son pied), on agrandit l'ombre et la zone où il
#     se fait toucher (Hurtbox), et on accroche Sparky au bout du canon.
#
#  Le dessin du MK n'est PAS enfant du sprite de la patate : le jeu fait
#  beaucoup rebondir ce sprite (marche, respiration), trop pour un engin
#  lourd. On le pose à côté, et on recopie à chaque image une PARTIE
#  seulement de ce mouvement (STADES.AMORTI), plus le sens gauche/droite.
#
#  Unity : un composant ajouté par code au GameObject du joueur.
# =============================================================================

const STADES = preload("res://mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre/content/characters/8r0_drill/ethmc_stades.gd")

var _joueur
var _index: = 0
var _sprite_mk: Sprite
var _canon: Sprite
var _rivet: Sprite
var _stade_affiche: = -1
var _forme_hurtbox: CircleShape2D
var _rayon_hurtbox_origine: = 21.0
var _pos_hurtbox_origine: = Vector2.ZERO
var _ombre_origine: = Vector2.ONE
var _barre_vie_origine: = Vector2.ZERO
var _pas_phase: = 0.0     # avance quand on marche (1 = un pas)
var _pas_force: = 0.0     # 0 = arrêté, 1 = en pleine marche


func _ready() -> void:
	_joueur = get_parent()
	_index = _joueur.player_index

	# Hurtbox : la forme de la scène est PARTAGÉE entre les joueurs (coop) :
	# on prend une copie à nous avant de la modifier
	var collision = _joueur.get_node("Hurtbox/Collision")
	_forme_hurtbox = collision.shape.duplicate()
	collision.shape = _forme_hurtbox
	_rayon_hurtbox_origine = _forme_hurtbox.radius
	_pos_hurtbox_origine = collision.position
	_barre_vie_origine = _joueur._life_bar_transform.position
	_ombre_origine = Vector2(abs(_joueur._shadow.scale.x), abs(_joueur._shadow.scale.y))

	# Le dessin du mecha, rangé dans le nœud « Animation » du joueur, à côté
	# du sprite de la patate (même repère que lui, sans ses rebonds)
	_sprite_mk = Sprite.new()
	_sprite_mk.centered = false
	_sprite_mk.visible = false
	_joueur._animation_node.get_parent().add_child(_sprite_mk)

	# Le canon, ENFANT du corps : il suit son rebond et son retournement.
	# use_parent_material : il flashe avec le corps quand on prend un coup.
	_canon = Sprite.new()
	_canon.centered = false
	_canon.use_parent_material = true
	_sprite_mk.add_child(_canon)
	# Un rivet par-dessus le pied du canon (seulement si le MK en a un)
	_rivet = Sprite.new()
	_rivet.texture = load(STADES.DOSSIER + "ethmc_rivet.png")
	_rivet.use_parent_material = true
	_rivet.visible = false
	_sprite_mk.add_child(_rivet)

	# Rattrapage : si le % a changé hors de la vague (plus tard : boutique)
	STADES.appliquer_stats(_index, _joueur)
	_afficher(STADES.stade(_index))


func _process(delta: float) -> void:
	# Mort : le jeu fait disparaître la patate (animation « death ») mais ne
	# connaît pas notre dessin. On le fait disparaître nous-mêmes, en fondu
	# rapide (0,25 s), puis on ne fait plus rien.
	if _joueur.dead:
		_sprite_mk.modulate.a = move_toward(_sprite_mk.modulate.a, 0.0, delta * 4.0)
		if _sprite_mk.modulate.a <= 0.0:
			_sprite_mk.visible = false
		return
	var s = STADES.stade(_index)
	if s != _stade_affiche:
		_afficher(s)
	if s > 0:
		_avancer_pas(s, delta)
		_suivre_patate()
		_viser(s, delta)
		_placer_armes(s)


func _afficher(s: int) -> void:
	_stade_affiche = s
	var en_mecha = s > 0

	# La patate du jeu : on cache sa texture (self_modulate ne touche PAS les
	# enfants), ses pieds et les objets qu'elle porte
	_joueur._animation_node.self_modulate.a = 0.0 if en_mecha else 1.0
	_joueur._legs.visible = not en_mecha
	for apparence in _joueur._item_appearances:
		if is_instance_valid(apparence):
			apparence.visible = not en_mecha

	var facteur = 1.0
	_sprite_mk.visible = en_mecha
	if en_mecha:
		var d = STADES.DONNEES[s]
		_sprite_mk.texture = load(STADES.DOSSIER + d.corps)
		# offset (et pas position) : le retournement gauche/droite se fait
		# autour des pieds, comme la patate
		_sprite_mk.offset = d.offset
		# Le canon : posé sur son attache, il tourne autour de son pied
		_canon.texture = load(STADES.DOSSIER + d.canon)
		_canon.position = d.attache
		_canon.offset = d.pivot
		_canon.rotation_degrees = STADES.CANON_REPOS
		_canon.scale.y = 1.0
		_canon_retourne = false
		var taille_rivet = d.get("rivet", 0.0)
		_rivet.visible = taille_rivet > 0.0
		_rivet.position = d.attache
		_rivet.scale = Vector2.ONE * taille_rivet
		facteur = d.hauteur / STADES.HAUTEUR_PATATE
		_suivre_patate()

	# Ombre (on garde son sens gauche/droite) et zone où l'on se fait toucher
	var sens = sign(_joueur._shadow.scale.x)
	if sens == 0:
		sens = 1
	_joueur._shadow.scale = Vector2(sens * _ombre_origine.x * facteur, -_ombre_origine.y * facteur)
	_forme_hurtbox.radius = _rayon_hurtbox_origine * facteur
	var collision = _joueur.get_node("Hurtbox/Collision")
	collision.position = _pos_hurtbox_origine
	# La barre de vie au-dessus de la tête : le jeu la colle à un point du
	# joueur (LifeBarTransform, un RemoteTransform2D qui « téléporte » la
	# barre à sa position). On remonte ce point de la hauteur gagnée.
	_joueur._life_bar_transform.position = _barre_vie_origine
	if en_mecha:
		# On remonte la zone au centre du dessin (la patate fait ~70 px)
		collision.position.y -= (STADES.DONNEES[s].hauteur - STADES.HAUTEUR_PATATE) / 2.0
		_joueur._life_bar_transform.position.y -= STADES.DONNEES[s].hauteur - STADES.HAUTEUR_PATATE

	# Sparky : caché et accroché au canon en mecha, normal à pied
	for arme in _joueur.current_weapons:
		if is_instance_valid(arme) and arme.has_method("ethmc_mode_mecha"):
			arme.ethmc_mode_mecha(en_mecha)
			arme.ethmc_regler_echelle(STADES.ECHELLE_RAYON[s], s)
	if not en_mecha:
		_joueur._weapons_container.update_weapons_positions(_joueur.current_weapons)


# Le jeu fait rebondir et s'écraser tout le nœud « Animation » du joueur
# quand il marche (player_move.tres : position y de -24 à -14 puis -29,
# échelle 1.2 x 0.8 puis 0.9 x 1.1). Notre dessin est rangé DANS ce nœud,
# il subirait tout. On ANNULE donc ce mouvement et on n'en garde qu'une
# part (STADES.AMORTI) : un engin lourd bouge peu.
# On recopie aussi la couleur et le matériau du sprite de la patate : le
# flash quand on prend un coup reste visible.
# SENS : le mecha regarde là où il marche ; seul le canon vise la cible.
const ETHMC_POSITION_ANIMATION = Vector2(0, -24)

func _suivre_patate() -> void:
	var patate: Sprite = _joueur._animation_node
	var anim: Node2D = patate.get_parent()
	# Le mecha regarde là où il MARCHE (comme la patate : le jeu retourne son
	# sprite selon le déplacement). Le canon, lui, tourne vers la cible.
	var sens = sign(patate.scale.x)
	if sens == 0:
		sens = 1
	var a = STADES.AMORTI
	var echelle_anim = Vector2(max(0.01, abs(anim.scale.x)), max(0.01, abs(anim.scale.y)))
	# Échelle voulue à l'écran : seulement une part de l'écrasement
	var voulue = Vector2.ONE.linear_interpolate(echelle_anim, a)
	_sprite_mk.scale = Vector2(sens * voulue.x / echelle_anim.x, voulue.y / echelle_anim.y)
	# Position voulue à l'écran : seulement une part du rebond
	var rebond = (anim.position - ETHMC_POSITION_ANIMATION) * a
	var voulu = ETHMC_POSITION_ANIMATION + rebond
	# Nos pas lourds (voir _avancer_pas) : le corps se soulève et penche
	var s = int(max(_stade_affiche, 0))
	var bosse = abs(sin(PI * _pas_phase))          # 0 au sol, 1 en haut du pas
	var balancier = sin(PI * _pas_phase)           # + puis - : gauche, droite
	voulu.y -= bosse * STADES.PAS_HAUTEUR[s] * _pas_force
	_sprite_mk.position = (voulu - anim.position) / echelle_anim
	_sprite_mk.rotation = patate.rotation * a + deg2rad(balancier * STADES.PAS_INCLINAISON * _pas_force)
	# VICTOIRE (fin de la vague 20) : le jeu joue l'animation « won » du
	# joueur. Elle ne bouge pas le nœud « Animation » (que l'on suit
	# ci-dessus) mais la PATATE elle-même (Animation/Sprite) : un petit saut
	# écrasé, puis elle monte à -823 px, aspirée par le rayon du vaisseau.
	# Notre mecha est un frère de la patate, pas son enfant : il restait au
	# sol. Pendant « won », on lui ajoute donc la position et l'écrasement
	# de la patate (les armes suivent : elles sont posées sur le canon).
	if _joueur._animation_player.current_animation == "won":
		_sprite_mk.position += patate.position
		_sprite_mk.scale *= Vector2(abs(patate.scale.x), abs(patate.scale.y))
	_sprite_mk.modulate = patate.modulate
	_sprite_mk.material = patate.material


# Les pas : la phase avance tant qu'on marche ; la « force » monte en
# douceur quand on démarre et redescend quand on s'arrête (pas d'arrêt sec).
# Une fois tout à fait arrêté, on remet la phase à 0 (le prochain départ
# commence par un pied au sol).
func _avancer_pas(s: int, delta: float) -> void:
	var marche = _joueur._current_movement.length() > 0.1
	_pas_force = move_toward(_pas_force, 1.0 if marche else 0.0, delta * STADES.PAS_DEMARRAGE)
	if marche or _pas_force > 0.0:
		_pas_phase += delta * STADES.PAS_PAR_SECONDE[s]
	if _pas_force <= 0.0:
		_pas_phase = 0.0


func _cible_sparky():
	for arme in _joueur.current_weapons:
		if is_instance_valid(arme) and arme.has_method("_ethmc_cible"):
			var cible = arme._ethmc_cible()
			if cible != null and arme._ethmc_vivant(cible):
				return cible
	return null


# Le canon tourne vers la cible de Sparky : on veut que le TUBE (pas la
# ligne pied -> bouche) pointe vers l'ennemi, depuis la bouche. Comme la
# bouche bouge quand le canon tourne, on fait le calcul deux fois (la 2e
# fois avec la bouche à sa nouvelle place) : c'est assez précis.
# Les calculs se font dans le repère du corps (retourné ou non) : la
# direction vers la cible y est ramenée avec affine_inverse().
# 360° : le canon peut viser partout. Quand la cible passe DERRIÈRE (plus
# de 90° par rapport à l'avant du mecha), on RETOURNE le dessin du canon
# verticalement (scale.y = -1), comme le jeu le fait pour les armes de la
# patate : sinon le canon serait dessiné la tête en bas.
# Retourné, le dessin est un miroir : la bouche (x, y) devient (x, -y) et
# l'angle propre du tube devient son opposé ; on en tient compte dans le
# calcul. (_placer_armes utilise to_global, qui applique déjà le miroir.)
# Petite marge (100° / 80°) pour ne pas retourner sans arrêt autour de 90°.
var _canon_retourne: = false


func _viser(s: int, delta: float) -> void:
	var d = STADES.DONNEES[s]
	var vise = deg2rad(STADES.CANON_REPOS)
	var cible = _cible_sparky()
	var retourne = false
	if cible != null:
		var inverse = _sprite_mk.global_transform.affine_inverse()
		var cible_locale = inverse.xform(cible.global_position)
		var direction = abs(wrapf((cible_locale - _canon.position).angle(), -PI, PI))
		var limite = deg2rad(80.0) if _canon_retourne else deg2rad(100.0)
		retourne = direction > limite
		var bouche_eff = Vector2(d.bouche.x, -d.bouche.y) if retourne else d.bouche
		var angle_eff = deg2rad(-d.angle_canon if retourne else d.angle_canon)
		vise = _canon.rotation
		for _i in 2:
			var bouche = _canon.position + bouche_eff.rotated(vise)
			vise = (cible_locale - bouche).angle() - angle_eff
		vise = wrapf(vise, -PI, PI)
	if retourne != _canon_retourne:
		_canon_retourne = retourne
		_canon.scale.y = -1.0 if retourne else 1.0
	_canon.rotation = lerp_angle(_canon.rotation, vise, min(1.0, delta * STADES.VITESSE_CANON))


# Chaque image : les armes au bout du canon (to_global tient compte de la
# rotation du canon, du retournement et du léger rebond du corps).
func _placer_armes(s: int) -> void:
	var point = _canon.to_global(STADES.DONNEES[s].bouche)
	for arme in _joueur.current_weapons:
		if is_instance_valid(arme):
			arme.global_position = point
