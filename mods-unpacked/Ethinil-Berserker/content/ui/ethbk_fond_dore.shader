// Fond doré de la Faucheuse d'âmes maudite (stade 5) :
// dégradé or (haut clair -> bas foncé) + un reflet qui traverse la case
// en diagonale à intervalle régulier. Réglages dans ethbk_fond_dore.tres.
shader_type canvas_item;

uniform vec4 top_color : hint_color = vec4(1.0, 0.922, 0.471, 0.95);
uniform vec4 bottom_color : hint_color = vec4(0.961, 0.667, 0.078, 0.95);
uniform vec4 shine_color : hint_color = vec4(1.0, 0.98, 0.78, 0.7);
uniform float shine_width = 0.12;     // largeur du reflet (part de la case)
uniform float shine_period = 2.5;     // secondes entre deux reflets
uniform float shine_duration = 0.8;   // durée d'un passage
uniform float corner_radius = 0.06;   // coins arrondis (part de la case)

float coin(vec2 uv, float r) {
	vec2 q = abs(uv - 0.5) - (0.5 - r);
	return length(max(q, 0.0)) - r;
}

void fragment() {
	vec4 c = mix(top_color, bottom_color, UV.y);
	float t = mod(TIME, shine_period) / shine_duration;
	if (t <= 1.0) {
		float x = (UV.x + (1.0 - UV.y) * 0.6) / 1.6;
		float pos = t * 2.2 - 0.6;
		float band = pow(clamp(1.0 - abs(x - pos) / shine_width, 0.0, 1.0), 1.5);
		c.rgb = mix(c.rgb, shine_color.rgb, band * shine_color.a);
	}
	c.a *= 1.0 - smoothstep(0.0, 0.01, coin(UV, corner_radius));
	COLOR = c;
}
