shader_type canvas_item;

// =============================================================================
//  CADRE DORÉ des quêtes ÉPIQUES sur l'écran du choix (mod Ethinil-Quests).
//  Posé sur un ColorRect de la taille de la carte : on ne dessine QUE le
//  contour (le fond et l'icône restent visibles dessous), avec un reflet
//  blanc qui traverse le cadre en diagonale de temps en temps.
//  Unity : un shader « UI » sur une Image.
// =============================================================================

uniform vec2 taille = vec2(96.0, 96.0);       // taille de la carte, en pixels (donnée par le script)
uniform float epaisseur = 4.0;                 // épaisseur du cadre, en pixels
uniform float rayon = 8.0;                     // arrondi des coins, en pixels
uniform vec4 couleur_haut : hint_color = vec4(1.0, 0.86, 0.38, 1.0);
uniform vec4 couleur_bas : hint_color = vec4(0.86, 0.52, 0.10, 1.0);
uniform float duree_passage = 0.9;             // le reflet traverse en ... secondes
uniform float pause = 2.6;                     // ... puis attend ... secondes
uniform float largeur_reflet = 0.12;           // largeur de la bande de lumière (0-1)

// Distance signée à un rectangle aux coins arrondis : négative dedans,
// 0 sur le bord, positive dehors (la formule classique « SDF » d'Inigo Quilez)
float boite_arrondie(vec2 p, vec2 demi, float r) {
	vec2 q = abs(p) - demi + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * taille - taille * 0.5;
	float d = boite_arrondie(p, taille * 0.5, rayon);
	// Opaque seulement dans la bande « epaisseur » le long du bord (bords adoucis d'1 px)
	float dans_cadre = smoothstep(-epaisseur - 1.0, -epaisseur, d) * (1.0 - smoothstep(-1.0, 0.0, d));
	vec3 c = mix(couleur_haut.rgb, couleur_bas.rgb, UV.y);
	// Le reflet : une bande diagonale qui avance de -0,2 à 1,2, puis une pause
	float t = mod(TIME, duree_passage + pause) / duree_passage;
	float position = (UV.x + UV.y) * 0.5;
	float reflet = 1.0 - smoothstep(0.0, largeur_reflet, abs(position - mix(-0.2, 1.2, t)));
	if (t > 1.0) { reflet = 0.0; }
	c = mix(c, vec3(1.0, 0.98, 0.88), reflet * 0.9);
	COLOR = vec4(c, dans_cadre);
}
