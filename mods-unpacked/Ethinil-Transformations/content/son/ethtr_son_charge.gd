extends Resource

# =============================================================================
#  Son de charge : un son qui accompagne le remplissage de la jauge (pendant
#  que le déclencheur est « en charge », ex. Concentration immobile) et qui
#  MONTE EN PUISSANCE avec elle.
#
#  À brancher dans la case « Charge Sound » d'une transformation.
#
#  Le principe : on ne fait pas un son aussi long que la jauge (trop lourd).
#  On prend DEUX courtes boucles du même son :
#    - « Soft Loop »   : la version douce (jauge vide) ;
#    - « Strong Loop » : la version forte (jauge pleine).
#  Elles tournent ensemble, et à chaque image le code règle, d'après le
#  remplissage de la jauge (de 0 à 1) :
#    - le mélange des deux (fondu croisé : on passe de l'une à l'autre) ;
#    - le volume (de « Volume Min » à « Volume Max », en dB) ;
#    - la hauteur (de « Pitch Min » à « Pitch Max » ; 1 = normal).
#  Conséquences :
#    - il bouge : la jauge s'arrête, le son s'éteint en douceur et se met en
#      PAUSE (il reprendra là où il en était) ;
#    - il est touché : la jauge recule, le son recule avec elle ;
#    - la jauge est pleine : le son s'arrête (place au jingle du palier).
#  Une seule boucle (« Strong Loop » vide) marche aussi : seuls le volume et
#  la hauteur changent alors.
#
#  Les deux boucles doivent avoir la même durée, et « Loop » coché à
#  l'import (onglet Import de Godot ; c'est le réglage par défaut des .ogg).
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Transformations/content/son/ethtr_son_charge_noeud.gd")

export(AudioStream) var soft_loop
export(AudioStream) var strong_loop
export(float) var volume_min = -18.0
export(float) var volume_max = -4.0
export(float) var pitch_min = 0.95
export(float) var pitch_max = 1.1
# Secondes pour s'éteindre / se rallumer quand la charge s'arrête / reprend
export(float) var fade_time = 0.15
# Secondes pour suivre la jauge : quand elle recule d'un coup (coup reçu),
# le son glisse en arrière au lieu de sauter
export(float) var follow_time = 0.25
# Bus audio du jeu : « Sound » = réglé par le volume des effets sonores
export(String) var bus = "Sound"


func creer(main, player_index: int, _joueur) -> void:
	if soft_loop == null:
		return
	var n = NOEUD.new()
	n.init(main, player_index, self)
	main.add_child(n)
