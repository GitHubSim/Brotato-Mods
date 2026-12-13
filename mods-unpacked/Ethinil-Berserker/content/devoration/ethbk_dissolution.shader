shader_type canvas_item;

// =============================================================================
//  DISSOLUTION : l'ennemi dévoré par la hache-démon se défait en lambeaux.
//
//  Un « bruit » (des valeurs au hasard mais lisses, calculées à partir de la
//  position dans l'image) donne à chaque pixel un seuil entre 0 et 1. Quand
//  « progres » dépasse ce seuil, le pixel disparaît (discard). Comme le bruit
//  est lisse, l'image se troue par plaques irrégulières, pas pixel par pixel.
//  Juste avant de disparaître, un pixel brille (le bord incandescent).
//
//  progres : 0 = intact, 1 = entièrement dissous (réglé par le script, image
//  par image). Pas besoin de texture de bruit : il est calculé ici.
// =============================================================================

uniform float progres : hint_range(0.0, 1.0) = 0.0;
uniform vec4 couleur_bord : hint_color = vec4(1.0, 0.35, 0.08, 1.0);
uniform float largeur_bord = 0.1;
// Taille des plaques (plus grand = plus petites plaques)
uniform float echelle = 7.0;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Bruit « lisse » : on mélange le hasard des 4 coins de chaque case
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x),
		mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float n = bruit(UV * echelle) * 0.65 + bruit(UV * echelle * 2.7) * 0.35;
	if (n < progres) {
		discard;
	}
	// L'ennemi noircit en se dissolvant
	vec3 c = tex.rgb * mix(1.0, 0.45, progres);
	// Le bord incandescent : là où le seuil est juste au-dessus de progres
	float bord = 1.0 - smoothstep(0.0, largeur_bord, n - progres);
	c = mix(c, couleur_bord.rgb * 1.5, bord * step(0.01, progres));
	COLOR = vec4(c, tex.a * COLOR.a);
}
