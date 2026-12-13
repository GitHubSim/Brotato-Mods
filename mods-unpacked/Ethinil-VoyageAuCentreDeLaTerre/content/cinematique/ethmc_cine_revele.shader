// =============================================================================
//  CINÉMATIQUE : le MK se dévoile de bas en haut (même idée que la jauge de
//  réparation, ui/ethmc_jauge.shader, avec sa ligne jaune qui ondule).
//
//  Le nœud (un TextureRect) affiche le MK en couleurs (TEXTURE). Au-dessus
//  de la ligne, on ne dessine que sa SILHOUETTE (couleur unie) ; en dessous,
//  le MK réparé. La ligne monte avec « progression » (0 -> 1).
//  Tous les « uniform » se règlent dans l'Inspecteur (Shader Param).
// =============================================================================
shader_type canvas_item;

uniform float progression : hint_range(0.0, 1.0) = 0.0;

// Où commence et finit le dessin dans l'image (fraction de la hauteur)
uniform float haut_dessin : hint_range(0.0, 1.0) = 0.02;
uniform float bas_dessin : hint_range(0.0, 1.0) = 0.98;

// Couleur de la silhouette (la partie pas encore réparée)
uniform vec4 couleur_silhouette : hint_color = vec4(0.07, 0.07, 0.09, 1.0);

// La ligne
uniform vec4 couleur_ligne : hint_color = vec4(1.0, 0.8, 0.15, 1.0);
uniform float epaisseur_ligne : hint_range(0.0, 0.05) = 0.006;
uniform float largeur_lueur : hint_range(0.0, 0.2) = 0.05;
uniform float intensite : hint_range(0.0, 4.0) = 1.6;

// L'ondulation
uniform float amplitude_vague : hint_range(0.0, 0.05) = 0.008;
uniform float frequence_vague = 18.0;
uniform float vitesse_vague = 2.0;

float hauteur_ligne(float x) {
	float ligne = mix(bas_dessin, haut_dessin, progression);
	ligne += sin(x * frequence_vague + TIME * vitesse_vague) * amplitude_vague;
	ligne += sin(x * frequence_vague * 2.06 - TIME * vitesse_vague * 1.55) * amplitude_vague * 0.5;
	return ligne;
}

void fragment() {
	vec4 neuf = texture(TEXTURE, UV);
	vec4 silhouette = vec4(couleur_silhouette.rgb, neuf.a);

	float ligne = hauteur_ligne(UV.x);
	// y grandit vers le BAS : « sous la ligne » = UV.y plus grand
	float repare = step(ligne, UV.y);
	vec4 couleur = mix(silhouette, neuf, repare);

	// La ligne seulement là où il y a du dessin (un peu à gauche/droite aussi)
	float masque = 0.0;
	for (int i = -1; i <= 1; i++) {
		masque = max(masque, texture(TEXTURE, vec2(UV.x + float(i) * 0.015, ligne)).a);
	}
	float visible = step(0.001, progression) * step(progression, 0.999);

	float ecart = abs(UV.y - ligne);
	float coeur = 1.0 - smoothstep(0.0, epaisseur_ligne, ecart);
	float lueur = 1.0 - smoothstep(0.0, largeur_lueur, ecart);
	float ajout = (coeur + lueur * 0.6) * intensite * visible * masque;

	COLOR.rgb = couleur.rgb + couleur_ligne.rgb * ajout;
	COLOR.a = max(couleur.a, coeur * visible * masque);
}
