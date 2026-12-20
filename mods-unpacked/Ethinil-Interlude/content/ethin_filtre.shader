// =============================================================================
//  LE FILTRE ET SES EFFETS, en un seul shader plein écran.
//  Il lit l'image déjà dessinée (SCREEN_TEXTURE : décor + personnages) et la
//  retouche. Tout ce qui est dessiné APRÈS lui (chiffres de dégâts,
//  interface, menus) n'est pas touché.
//  Les réglages arrivent par les « uniform », écrits par ethin_filtre_noeud.gd.
//  Aucune image de bruit : le hasard est calculé (hasard()).
// =============================================================================
shader_type canvas_item;
render_mode unshaded;

// 0 aucun, 1 noir et blanc, 2 sépia, 3 Mexique, 4 nuit, 5 teinte
uniform float filtre = 0.0;
uniform float force_filtre = 0.0;
uniform vec4 teinte : hint_color = vec4(1.0, 0.75, 0.75, 1.0);
uniform float pellicule = 0.0;
uniform float glitch = 0.0;
uniform float sous_eau = 0.0;
uniform float vignette = 0.0;
uniform float pluie = 0.0;
uniform float sang = 0.0;
uniform float neige = 0.0;
uniform sampler2D image;
uniform float force_image = 0.0;
uniform vec2 taille_ecran = vec2(1920.0, 1080.0);

// Un nombre « au hasard » entre 0 et 1, toujours le même pour le même point
float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Un bruit doux (des taches floues), pour les bords irréguliers du sang
float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x), mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0, 1.0)), f.x), f.y);
}

// PIÈGE de Godot 3 : SCREEN_UV compte la hauteur depuis le BAS de l'écran
// (0 = en bas, 1 = en haut). Pour ce qui tombe, on la retourne : 0 = en haut.
vec2 depuis_le_haut(vec2 uv) {
	return vec2(uv.x, 1.0 - uv.y);
}

// Une couche de pluie : l'écran est coupé en colonnes ; dans certaines, un
// trait descend. Rend 0 (rien) à 1 (le bout clair de la goutte, en bas).
float pluie_couche(vec2 uv, float t, float colonnes, float vitesse, float graine) {
	vec2 p = depuis_le_haut(uv);
	p.x *= taille_ecran.x / taille_ecran.y;   // des colonnes de même largeur partout
	p.x += p.y * 0.2;                          // un peu penchée
	p *= colonnes;
	float col = floor(p.x);
	float h = hasard(vec2(col, graine));
	// Où en est la goutte de cette colonne (0 à 1, en boucle) ; quand t
	// augmente, elle descend
	float y = fract(p.y * 0.08 - t * vitesse * 4.0 * (0.8 + 0.4 * h) + h);
	float fx = abs(fract(p.x) - 0.5);
	float trait = (1.0 - smoothstep(0.02, 0.06, fx)) * (1.0 - step(0.14, y)) * (y / 0.14);
	return trait * step(0.35, hasard(vec2(col, graine + 7.0)));
}

// Une couche de neige : l'écran est coupé en cases ; dans certaines, un
// flocon. Toute la couche descend doucement en se balançant.
float neige_couche(vec2 uv, float t, float cases, float vitesse, float taille, float graine) {
	vec2 p = depuis_le_haut(uv);
	p.x *= taille_ecran.x / taille_ecran.y;
	// Lire plus haut à chaque instant = les flocons descendent
	p.y -= t * vitesse;
	// Le balancement : un peu à gauche, un peu à droite
	p.x += sin(t * 1.3 + p.y * 6.0 + graine) * 0.02;
	p *= cases;
	vec2 cas = floor(p);
	vec2 f = fract(p);
	float h = hasard(cas + graine);
	vec2 centre = vec2(0.2 + 0.6 * hasard(cas + graine + 1.0), 0.2 + 0.6 * hasard(cas + graine + 2.0));
	float r = taille * (0.5 + 0.5 * h);
	return (1.0 - smoothstep(r * 0.4, r, length(f - centre))) * step(0.45, h);
}

// Une tache de sang : un rond au bord déchiqueté, plus quelques gouttelettes
// projetées autour. p et centre en « hauteurs d'écran » (pas déformés).
float tache(vec2 p, vec2 centre, float r, float graine) {
	vec2 d = p - centre;
	float a = atan(d.y, d.x);
	// Le bruit est lu sur un cercle (cos, sin) : pas de raccord visible
	vec2 cercle = vec2(cos(a), sin(a));
	float bord = r * (0.7 + 0.35 * bruit(cercle * 2.5 + graine) + 0.2 * bruit(cercle * 7.0 + graine * 3.0));
	float t = 1.0 - smoothstep(bord - 0.004, bord, length(d));
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float ang = hasard(vec2(graine, fi)) * 6.2831;
		float loin = r * (1.15 + 1.1 * hasard(vec2(fi, graine)));
		vec2 g = centre + vec2(cos(ang), sin(ang)) * loin;
		float rg = r * (0.05 + 0.12 * hasard(vec2(graine + 2.0, fi)));
		t = max(t, 1.0 - smoothstep(rg - 0.003, rg, length(p - g)));
	}
	return t;
}

// Les reflets de lumière au fond de l'eau (« caustiques ») : une formule
// classique de turbulence, qui donne un réseau de lignes claires qui danse
float caustique(vec2 uv, float t) {
	vec2 p = mod(uv * 6.2831, 6.2831) - 250.0;
	vec2 i = p;
	float c = 1.0;
	float inten = 0.005;
	for (int n = 0; n < 4; n++) {
		float tt = t * (1.0 - (3.5 / float(n + 1)));
		i = p + vec2(cos(tt - i.x) + sin(tt + i.y), sin(tt - i.y) + cos(tt + i.x));
		c += 1.0 / length(vec2(p.x / (sin(i.x + tt) / inten), p.y / (cos(i.y + tt) / inten)));
	}
	c /= 4.0;
	c = 1.17 - pow(c, 1.4);
	return clamp(pow(abs(c), 8.0), 0.0, 1.0);
}

vec3 colorer(vec3 c) {
	// La luminosité perçue : l'œil voit le vert plus clair que le bleu
	float gris = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 r;
	if (filtre < 1.5) {
		r = vec3(gris);
	} else if (filtre < 2.5) {
		// Sépia : chaque canal est un mélange des trois (la recette classique)
		r = vec3(dot(c, vec3(0.393, 0.769, 0.189)), dot(c, vec3(0.349, 0.686, 0.168)), dot(c, vec3(0.272, 0.534, 0.131)));
	} else if (filtre < 3.5) {
		// « Mexique » : moins de couleurs, tout tire vers le jaune-orangé, plus de contraste
		r = mix(vec3(gris), c, 0.6) * vec3(1.2, 1.0, 0.55) + vec3(0.05, 0.03, 0.0);
		r = (r - 0.5) * 1.15 + 0.5;
	} else if (filtre < 4.5) {
		// Nuit : presque gris, bleuté, plus sombre
		r = mix(vec3(gris), c, 0.35) * vec3(0.55, 0.7, 1.05) * 0.8;
	} else {
		// Teinte : comme un CanvasModulate, on multiplie
		r = c * teinte.rgb;
	}
	return clamp(r, 0.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;

	// --- Ce qui DÉPLACE l'image : on change l'endroit où on lit l'écran
	// Sous l'eau : une petite ondulation
	uv += vec2(sin(uv.y * 30.0 + t * 2.0), cos(uv.x * 24.0 + t * 1.7)) * 0.0025 * sous_eau;
	// Glitch : des rafales (environ 6 tirages par seconde) ; pendant une
	// rafale, certaines bandes horizontales sautent de côté
	float instant = floor(t * 20.0);
	float rafale = step(1.0 - 0.45 * glitch, hasard(vec2(floor(t * 6.0), 1.3)));
	float bande = floor(uv.y * 18.0);
	float casse = step(0.7, hasard(vec2(bande, instant))) * rafale;
	uv.x += (hasard(vec2(bande, instant + 5.0)) - 0.5) * 0.12 * glitch * casse;
	// Rouge et bleu lus un peu à côté : les couleurs « bavent »
	float ecart = (0.002 + 0.008 * rafale) * glitch;
	vec3 c;
	c.r = texture(SCREEN_TEXTURE, uv + vec2(ecart, 0.0)).r;
	c.g = texture(SCREEN_TEXTURE, uv).g;
	c.b = texture(SCREEN_TEXTURE, uv - vec2(ecart, 0.0)).b;
	if (glitch > 0.0) {
		// Quelques blocs de pixels de couleur au hasard, pendant les rafales
		vec2 bloc = floor(SCREEN_UV * vec2(32.0, 18.0));
		float b = step(0.985, hasard(bloc + instant)) * rafale * glitch;
		c = mix(c, vec3(hasard(bloc), hasard(bloc + 1.0), hasard(bloc + 2.0)), b);
	}

	// --- Le FILTRE (la couleur)
	if (filtre > 0.5) {
		c = mix(c, colorer(c), force_filtre);
	}

	// --- Les EFFETS posés par-dessus
	if (sous_eau > 0.0) {
		float k = caustique(SCREEN_UV * vec2(2.4, 1.35), t * 0.5);
		c = mix(c, c * vec3(0.55, 0.8, 1.0), 0.55 * sous_eau) + vec3(0.35, 0.55, 0.6) * k * 0.5 * sous_eau;
	}
	if (pellicule > 0.0) {
		// 18 images par seconde, comme un vieux projecteur
		float image_film = floor(t * 18.0);
		// Grain
		c += (hasard(floor(SCREEN_UV * taille_ecran * 0.5) + image_film) - 0.5) * 0.16 * pellicule;
		// Deux rayures verticales qui changent de place 4 fois par seconde
		for (int i = 0; i < 2; i++) {
			float fi = float(i);
			float x = hasard(vec2(floor(t * 4.0), fi + 3.0));
			float la = step(0.4, hasard(vec2(floor(t * 4.0), fi + 11.0)));
			float trait = 1.0 - smoothstep(0.0, 2.0 / taille_ecran.x, abs(SCREEN_UV.x - x - sin(SCREEN_UV.y * 7.0 + fi) * 0.002));
			c = mix(c, c * 0.45, trait * la * pellicule);
		}
		// Poussières : quelques points noirs
		float poussiere = step(0.9993, hasard(floor(SCREEN_UV * taille_ecran / 6.0) + image_film * 1.7));
		c = mix(c, vec3(0.05), poussiere * pellicule);
		// L'image scintille un peu
		c *= 1.0 - 0.07 * pellicule * hasard(vec2(image_film, 2.0));
	}
	if (pluie > 0.0) {
		c = mix(c, c * vec3(0.8, 0.85, 0.95), 0.4 * pluie);
		float g = pluie_couche(SCREEN_UV, t, 90.0, 0.9, 1.0) * 0.5 + pluie_couche(SCREEN_UV, t, 40.0, 1.3, 2.0);
		c += vec3(0.75, 0.8, 0.85) * g * 0.35 * pluie;
	}
	if (neige > 0.0) {
		// Un peu plus froid et plus clair, puis trois couches : loin (petits,
		// lents), milieu, près (gros, plus rapides)
		c = mix(c, c * vec3(0.9, 0.95, 1.05) + 0.05, 0.3 * neige);
		float n = neige_couche(SCREEN_UV, t, 14.0, 0.05, 0.09, 1.0) * 0.6;
		n = max(n, neige_couche(SCREEN_UV, t, 8.0, 0.09, 0.08, 2.0) * 0.85);
		n = max(n, neige_couche(SCREEN_UV, t, 4.0, 0.15, 0.06, 3.0));
		c = mix(c, vec3(0.97, 0.98, 1.0), n * neige);
	}
	// Bords sombres (la pellicule en ajoute un peu toute seule)
	float v = max(vignette, 0.5 * pellicule);
	if (v > 0.0) {
		vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.75);
		c *= 1.0 - v * smoothstep(0.2, 0.62, length(d));
	}
	if (sang > 0.0) {
		vec2 p = SCREEN_UV * vec2(taille_ecran.x / taille_ecran.y, 1.0);
		float l = taille_ecran.x / taille_ecran.y;
		float taille = mix(0.6, 1.0, sang);
		float s = tache(p, vec2(0.04, 0.07), 0.13 * taille, 1.0);
		s = max(s, tache(p, vec2(l - 0.08, 0.93), 0.16 * taille, 2.0));
		s = max(s, tache(p, vec2(-0.01, 0.62), 0.08 * taille, 3.0));
		s = max(s, tache(p, vec2(l - 0.15, 0.04), 0.07 * taille, 4.0));
		s = max(s, tache(p, vec2(0.28, 0.99), 0.06 * taille, 5.0));
		// Rouge sombre, un peu plus clair par endroits (le sang n'est pas plat)
		vec3 rouge = mix(vec3(0.33, 0.01, 0.02), vec3(0.6, 0.04, 0.05), bruit(p * 18.0));
		c = mix(c, rouge, s * 0.88 * sang);
	}
	if (force_image > 0.0) {
		// SCREEN_UV part du BAS de l'écran, une image part du HAUT : on retourne
		vec4 im = texture(image, depuis_le_haut(SCREEN_UV));
		c = mix(c, im.rgb, im.a * force_image);
	}
	COLOR = vec4(c, 1.0);
}
