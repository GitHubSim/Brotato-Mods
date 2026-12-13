shader_type canvas_item;

// =============================================================================
//  La barre de vie MORDUE (posé sur la barre pendant la morsure seulement).
//
//  Tout ce qui dépasse « garde » (la part de la barre qu'on garde, de 0 à 1)
//  n'est pas dessiné : fond, remplissage rouge ET cadre. Le bord n'est pas
//  droit : il fait des dents en V, comme une trace de mâchoire.
//  « discard » = ce pixel n'est pas dessiné du tout (on voit ce qu'il y a
//  derrière, le jeu).
//  Unity : un shader avec clip() dans le fragment.
// =============================================================================

uniform float garde : hint_range(0.0, 1.0) = 1.0;
// true : on mord le côté GAUCHE de la barre (joueurs à droite de l'écran)
uniform bool depuis_gauche = false;
// Nombre de dents sur la hauteur de la barre, et leur profondeur (part de
// la largeur de la barre)
uniform float dents = 3.0;
uniform float profondeur = 0.035;

void fragment() {
	float x = depuis_gauche ? 1.0 - UV.x : UV.x;
	// 0 au creux d'une dent, 1 à sa pointe
	float v = abs(fract(UV.y * dents) - 0.5) * 2.0;
	if (garde < 1.0 && x > garde - profondeur * v) {
		discard;
	}
	COLOR = texture(TEXTURE, UV) * COLOR;
}
