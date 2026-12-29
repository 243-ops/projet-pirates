shader_type spatial;
// Glace de mer et de glacier : cœur bleu, bulles et fêlures en profondeur, croûte givrée par endroits, neige sur le dessus.
// `lac` = 1 : nappe plate et sombre, zébrée de fêlures blanches, balayée par la neige.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 coeur : source_color = vec3(0.045, 0.23, 0.36);
uniform vec3 clair : source_color = vec3(0.6, 0.82, 0.9);
uniform float neige = 1.0;
uniform float lac = 0.0;
uniform float jour = 1.0;
// Cascade gelée : les veines suivent la chute.
uniform float coulee = 0.0;
varying vec3 monde;
varying vec3 normale;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

float motif(vec3 p, vec3 w) {
	return texture(bruit, p.zy).r * w.x + texture(bruit, p.xz).r * w.y + texture(bruit, p.xy).r * w.z;
}

// Réseau de fêlures : distance à la frontière entre cellules.
float felure(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = fract(sin(vec2(dot(i + o, vec2(127.1, 311.7)), dot(i + o, vec2(269.5, 183.3)))) * 43758.5);
			float d = length(o + h - f);
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	return b - a;
}

void fragment() {
	vec3 vue = normalize(monde - CAMERA_POSITION_WORLD);
	vec3 w = pow(abs(normale), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 etire = vec3(1.0, mix(1.0, 0.09, coulee), 1.0);
	float surface = motif(monde * 0.35 * etire, w);
	float fin = motif(monde * 1.3 * etire, w);
	vec3 c;
	float r;
	float n;
	if (lac > 0.5) {
		vec2 u = monde.xz + (texture(bruit, monde.xz * 0.16).rg - 0.45) * 1.6;
		vec2 fond = vue.xz / max(-vue.y, 0.25);
		float d0 = felure(u * 0.32);
		float d1 = felure(u * 0.32 + fond * 0.07);
		float d2 = felure(u * 0.85 + 3.0);
		float trait0 = smoothstep(0.022, 0.0, d0) + 0.45 * smoothstep(0.12, 0.0, d1) * smoothstep(0.3, 0.6, surface);
		float trait1 = smoothstep(0.03, 0.0, d2) * smoothstep(0.42, 0.6, fin);
		float bulles = smoothstep(0.62, 0.72, texture(bruit, (monde.xz + fond * 0.4) * 0.9).r) * 0.35;
		c = mix(coeur * 0.55, coeur * 1.7, smoothstep(0.25, 0.7, texture(bruit, (monde.xz + fond * 0.8) * 0.07).r));
		c = mix(c, vec3(0.74, 0.86, 0.93), clamp(trait0 * 0.75 + trait1 * 0.4 + bulles, 0.0, 1.0));
		// Congères en langues, couchées par le vent.
		float langue = texture(bruit, vec2(monde.x * 0.05 + monde.z * 0.02, monde.z * 0.22 - monde.x * 0.07)).r;
		n = smoothstep(0.52, 0.66, langue + (fin - 0.45) * 0.25) * neige;
		r = 0.07 + 0.2 * smoothstep(0.4, 0.7, surface) + trait0 * 0.2;
	} else {
		float bord = pow(1.0 - clamp(abs(dot(vue, normale)), 0.0, 1.0), 2.0);
		float dedans = motif((monde + vue * 0.7) * mix(vec3(0.16, 0.42, 0.16), vec3(0.6, 0.04, 0.6), coulee), w);
		float trait0 = smoothstep(0.035, 0.0, abs(motif((monde + vue * 0.3) * 0.13, w) - 0.45));
		c = mix(coeur, clair, clamp(bord * 0.55 + smoothstep(0.3, 0.68, dedans) * 0.8 - 0.08, 0.0, 1.0));
		c = mix(c, vec3(0.86, 0.94, 0.98), trait0 * 0.5 * (1.0 - coulee));
		// Croûte givrée, blanche et mate.
		float croute = smoothstep(0.46 - coulee * 0.2, 0.62 + coulee * 0.15, surface + (fin - 0.45) * 0.4);
		c = mix(c, vec3(0.72, 0.82, 0.88), croute * 0.7);
		n = smoothstep(0.52, 0.72, normale.y + (surface - 0.45) * mix(0.6, 0.15, coulee) + (fin - 0.45) * 0.3) * neige;
		r = mix(0.1, 0.6, croute);
		c = mix(c, coeur * 1.3, (1.0 - smoothstep(-0.1, 0.35, monde.y + (fin - 0.45) * 0.3)) * 0.6);
	}
	ALBEDO = mix(c, vec3(0.80, 0.86, 0.93) * (0.9 + 0.22 * fin), n);
	// La lumière du ciel traverse la glace.
	EMISSION = c * vec3(0.05, 0.09, 0.12) * (1.0 - n) * (1.0 - lac * 0.7) * jour;
	NORMAL_MAP = texture(relief, normale.y > 0.7 ? monde.xz * 0.3 : (abs(normale.x) > abs(normale.z) ? monde.zy * 0.3 : monde.xy * 0.3)).rgb;
	NORMAL_MAP_DEPTH = lac > 0.5 ? 0.06 : mix(0.55, 0.3, n);
	ROUGHNESS = mix(r, 0.75, n);
	SPECULAR = mix(0.65, 0.35, n);
}
