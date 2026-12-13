extends "res://entities/birth/entity_birth.gd"

# =============================================================================
#  Signalisations au sol (les croix qui annoncent une apparition).
#
#  Le jeu les colore selon ce qui va apparaître (set_color) :
#    ennemi -> rouge, arbre -> vert, tourelle/familier -> bleu,
#    ennemi charmé -> couleur du charme.
#  Pour le Berserker, la Folie brouille tout : TOUTES les signalisations
#  deviennent rouges (même teinte que celles des ennemis). La forme de la
#  croix ne change pas.
#
#  Coop : même règle de partage que les matériaux et les arbres rouges
#  (ETHBK_COMMUN.tirer_ambiance) : seul, 100 % ; 1 Berserker sur 4 joueurs,
#  une signalisation sur 4 environ.
# =============================================================================

const ETHBK_COMMUN = preload("res://mods-unpacked/Ethinil-Berserker/content/ethbk_commun.gd")


func set_color() -> void:
	.set_color()
	if type == EntityType.ENEMY and request.charmed_by == -1:
		return
	if not ETHBK_COMMUN.tirer_ambiance():
		return
	# Exactement le calcul du jeu pour un ennemi : la couleur « négative »
	# des réglages (daltonisme compris), éclaircie de 0,22
	var rouge = Color(ProgressData.settings.color_negative)
	_color = Color(min(1, rouge.r + 0.22), min(1, rouge.g + 0.22), min(1, rouge.b + 0.22), 1.0)
