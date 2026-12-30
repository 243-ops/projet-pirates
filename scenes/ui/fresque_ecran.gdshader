shader_type canvas_item;
// La fresque vue de près pendant la fouille : pierre gravée éclairée de côté, terre à brosser, morceaux à remettre.
#include "res://scenes/ui/fresque.gdshaderinc"
uniform sampler2D relief : filter_linear_mipmap;
uniform sampler2D terre : filter_linear;          // rouge = ce qu'il reste de terre
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 pierre : source_color = vec3(0.70, 0.63, 0.52);
uniform vec3 sable : source_color = vec3(0.63, 0.49, 0.32);
uniform vec2 lampe = vec2(0.25, 0.2);              // la lumière suit la main
uniform int seul = -1;                             // un seul morceau, ou -1 pour toute la pierre
uniform float fissures = 0.0;
uniform float ombre = 0.0;
uniform float ocre = 0.35;

float haut(vec2 uv) { return texture(relief, uv).r; }

void fragment() {
	vec2 q = morceau(UV);
	if (seul >= 0 && int(q.x + 0.5) != seul) { discard; }
	vec2 e = vec2(1.0 / 1024.0, 1.0 / 768.0) * 1.3;
	float h = haut(UV);
	float t = texture(terre, UV).r;
	float g = texture(grain, UV * vec2(5.3, 4.0)).r;
	float gros = texture(grain, UV * vec2(1.3, 1.0) + 0.3).r;
	// La terre s'en va d'abord des bosses, elle reste dans les creux.
	float couche = smoothstep(0.30, 0.62, t + (0.62 - h) * 0.42 * smoothstep(0.02, 0.2, t) + (g - 0.5) * 0.28);
	vec2 pente = vec2(haut(UV + vec2(e.x, 0.0)) - haut(UV - vec2(e.x, 0.0)), haut(UV + vec2(0.0, e.y)) - haut(UV - vec2(0.0, e.y)));
	float gs = 0.0045;
	vec2 pente_terre = vec2(texture(grain, UV * vec2(5.3, 4.0) + vec2(gs, 0.0)).r - g, texture(grain, UV * vec2(5.3, 4.0) + vec2(0.0, gs)).r - g) * 2.4
		+ vec2(texture(terre, UV + vec2(0.006, 0.0)).r - t, texture(terre, UV + vec2(0.0, 0.008)).r - t) * 1.6;
	vec3 n = normalize(vec3(mix(-pente * 5.5, -pente_terre, couche), 1.0));
	vec3 l = normalize(vec3((lampe - UV) * vec2(1.333, 1.0) * 1.3, 0.55));
	float lumiere = max(dot(n, l), 0.0);
	float proche = 1.0 / (1.0 + 1.5 * dot(lampe - UV, lampe - UV));
	vec3 roche = pierre * (0.72 + 0.5 * h) * (0.88 + 0.24 * gros);
	roche = mix(roche, roche * vec3(0.98, 0.62, 0.42), ocre * smoothstep(0.62, 0.40, h) * (0.5 + 0.5 * gros));
	vec3 sol = sable * (0.72 + 0.55 * g) * (0.8 + 0.4 * gros);
	vec3 c = mix(roche, sol, couche) * (0.30 + 1.05 * lumiere * proche);
	float bord = smoothstep(0.0, 0.012, q.y);
	c *= mix(1.0, 0.30 + 0.70 * bord, max(fissures, seul >= 0 ? 0.75 : 0.0) * (1.0 - couche));
	c += (seul >= 0 ? 0.10 : 0.0) * smoothstep(0.022, 0.012, q.y) * smoothstep(0.006, 0.012, q.y);
	COLOR = vec4(mix(c, vec3(0.03, 0.02, 0.015), ombre), COLOR.a * (ombre > 0.5 ? 0.5 : 1.0));
}
