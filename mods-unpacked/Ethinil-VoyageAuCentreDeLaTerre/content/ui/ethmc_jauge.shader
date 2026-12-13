// =============================================================================
//  JAUGE DE RÉPARATION de 8R0-DR1LL (shader « canvas_item » = pour l'UI / 2D)
//  (la version testée dans test_jauge.tscn, reprise telle quelle dans le mod :
//   fenêtre du mecha + petit bouton de la boutique)
//
//  Le nœud qui porte ce shader (un TextureRect) affiche l'ÉPAVE : c'est sa
//  texture normale, que le shader lit avec TEXTURE.
//  Le MECHA NEUF est donné en plus dans « Texture Neuf ».
//  Sous la ligne de réparation on dessine le neuf, au-dessus l'épave, et
//  sur la ligne une bande jaune qui ondule et brille.
//
//  Unity : c'est l'équivalent d'un shader de matériau d'UI (Shader Graph
//  « Sprite Unlit ») avec deux textures et un paramètre Progress.
//  Tous les réglages ci-dessous (« uniform ») apparaissent dans l'Inspecteur,
//  dans le ShaderMaterial du nœud, rubrique « Shader Param ».
// =============================================================================
shader_type canvas_item;

// Le mecha neuf (MK4), même cadrage que l'épave
uniform sampler2D texture_neuf;

// 0 = rien de réparé, 1 = tout réparé. Le script de la jauge le change.
uniform float progression : hint_range(0.0, 1.0) = 0.0;

// Où commence et finit le dessin dans l'image (en fraction de la hauteur) :
// la ligne part des pieds (bas_dessin) et monte jusqu'au canon (haut_dessin).
uniform float haut_dessin : hint_range(0.0, 1.0) = 0.05;
uniform float bas_dessin : hint_range(0.0, 1.0) = 0.91;

// La ligne de réparation
uniform vec4 couleur_ligne : hint_color = vec4(1.0, 0.8, 0.15, 1.0);
uniform float epaisseur_ligne : hint_range(0.0, 0.05) = 0.006;
uniform float largeur_lueur : hint_range(0.0, 0.2) = 0.04;
uniform float intensite : hint_range(0.0, 4.0) = 1.4;

// L'ondulation (deux vagues mélangées, pour que ce soit moins régulier)
uniform float amplitude_vague : hint_range(0.0, 0.05) = 0.008;
uniform float frequence_vague = 18.0;
uniform float vitesse_vague = 2.0;

// Hauteur de la ligne pour une colonne x donnée (en UV, 0 = haut de l'image)
float hauteur_ligne(float x) {
	float ligne = mix(bas_dessin, haut_dessin, progression);
	ligne += sin(x * frequence_vague + TIME * vitesse_vague) * amplitude_vague;
	ligne += sin(x * frequence_vague * 2.06 - TIME * vitesse_vague * 1.55) * amplitude_vague * 0.5;
	return ligne;
}

void fragment() {
	vec4 epave = texture(TEXTURE, UV);
	vec4 neuf = texture(texture_neuf, UV);

	float ligne = hauteur_ligne(UV.x);

	// En 2D, y grandit vers le BAS : « sous la ligne » = UV.y plus grand.
	// step(a, b) vaut 1 si b >= a, sinon 0 (comme un « if » sans if).
	float repare = step(ligne, UV.y);
	vec4 couleur = mix(epave, neuf, repare);

	// La ligne ne s'affiche que sur la largeur du dessin : on regarde s'il y a
	// du dessin à la hauteur de la ligne, juste ici et un peu à gauche/droite.
	float masque = 0.0;
	for (int i = -1; i <= 1; i++) {
		vec2 point = vec2(UV.x + float(i) * 0.015, ligne);
		masque = max(masque, max(texture(TEXTURE, point).a, texture(texture_neuf, point).a));
	}

	// Pas de ligne à 0 % ni à 100 %
	float visible = step(0.001, progression) * step(progression, 0.999);

	// Distance à la ligne -> cœur fin et lueur plus large qui s'estompe
	float ecart = abs(UV.y - ligne);
	float coeur = 1.0 - smoothstep(0.0, epaisseur_ligne, ecart);
	float lueur = 1.0 - smoothstep(0.0, largeur_lueur, ecart);
	float ajout = (coeur + lueur * 0.6) * intensite * visible * masque;

	COLOR.rgb = couleur.rgb + couleur_ligne.rgb * ajout;
	COLOR.a = max(couleur.a, coeur * visible * masque);
}
