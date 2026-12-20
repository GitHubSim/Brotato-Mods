extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « FONDU ».
#    Fade In  : l'écran est couvert, puis on découvre le jeu ;
#    Fade Out : l'écran se couvre, et le RESTE (phrases et images passent
#               par-dessus) jusqu'à un Fade In ou la fin de l'interlude ;
#    Flash    : un éclair, l'écran se couvre d'un coup puis se découvre.
#  Entre deux lieux : Fade Out, un mouvement de caméra de 0 s, Fade In.
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_fondu_noeud.gd")

enum Fade { FADE_IN, FADE_OUT, FLASH }

export(Fade) var fade = Fade.FADE_IN
# Noir le plus souvent ; blanc pour un flash ou un réveil
export(Color, RGB) var color = Color(0, 0, 0)
export(float, 0.05, 10.0) var seconds = 1.0
export(AudioStream) var sound = null


# Fade In : l'écran est couvert dès maintenant (sinon, on verrait le jeu
# pendant que les barres entrent)
func preparer(lecteur) -> void:
	if fade == Fade.FADE_IN:
		lecteur.ecran.voiler(color, 1.0, 0.0)


func creer_noeud() -> Node:
	return NOEUD.new()
