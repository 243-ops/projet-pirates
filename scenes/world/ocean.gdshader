shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// La mer : vagues (mêmes formules que scripts/mer.gd), eau turquoise au bord et bleue au large,
// fond visible à travers l'eau, écume sur les rives, les coques et les crêtes.

uniform vec4 vagues[4];
uniform vec3 iles[16];
uniform int nombre_iles = 0;
uniform float temps = 0.0;
// Sillage du bateau du joueur : x, z, âge (s), force. Rempli par scripts/mer.gd.
uniform vec4 sillage[24];
uniform int nombre_sillage = 0;
uniform vec3 couleur_bord : source_color = vec3(0.12, 0.72, 0.70);
uniform vec3 couleur_large : source_color = vec3(0.014, 0.20, 0.36);
uniform sampler2D rides : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D profondeurs : hint_depth_texture, filter_nearest, repeat_disable;

varying vec3 monde;
varying float crete;
varying float calme;

float force(vec2 p) {
	float f = 1.0;
	for (int i = 0; i < nombre_iles; i++) {
		f = min(f, clamp((length(p - iles[i].xy) - iles[i].z) / 45.0, 0.12, 1.0));
	}
	return f;
}

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = 0.0;
	vec2 pente = vec2(0.0);
	float loin = 1.0 - smoothstep(250.0, 700.0, length(VERTEX.xz));
	for (int i = 0; i < 4; i++) {
		vec4 v = vagues[i];
		float k = TAU / v.z;
		float a = dot(monde.xz, v.xy) * k + temps * sqrt(9.8 * k) * 0.8;
		float s = sin(a);
		h += v.w * (s + 0.35 * s * s - 0.17);
		pente += v.xy * v.w * k * cos(a) * (1.0 + 0.7 * s);
	}
	calme = force(monde.xz);
	h *= calme * loin;
	pente *= calme * loin;
	crete = h;
	VERTEX.y += h;
	monde.y += h;
	NORMAL = normalize(vec3(-pente.x, 1.0, -pente.y));
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

// Écume du sillage : deux bourrelets qui s'écartent et un bouillon au milieu.
float ecume_sillage(vec2 p, float motif) {
	float total = 0.0;
	for (int i = 0; i + 1 < nombre_sillage; i++) {
		vec2 a = sillage[i].xy;
		vec2 b = sillage[i + 1].xy;
		vec2 ab = b - a;
		float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.01), 0.0, 1.0);
		float d = length(p - a - ab * t);
		float age = mix(sillage[i].z, sillage[i + 1].z, t);
		float f = mix(sillage[i].w, sillage[i + 1].w, t) * exp(-age * 0.35);
		float large = 1.1 + age * 0.75;
		float bords = exp(-pow((d - large) * 1.6, 2.0));
		float milieu = (1.0 - smoothstep(0.0, large, d)) * exp(-age * 0.8) * 0.55;
		total = max(total, f * (bords * 0.6 + milieu));
	}
	return total * smoothstep(0.42, 0.78, motif + total * 0.28);
}

float distance_scene(vec2 uv, mat4 inverse_projection) {
	float p = texture(profondeurs, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = inverse_projection * vec4(vec3(uv, p) * 2.0 - 1.0, 1.0);
#else
	vec4 v = inverse_projection * vec4(uv * 2.0 - 1.0, p, 1.0);
#endif
	return -v.z / v.w;
}

void fragment() {
	float recul = -VERTEX.z;
	float proche = 1.0 / (1.0 + recul * recul * 0.00012);
	// Petites rides : deux couches qui glissent, plus une grande pour casser la répétition.
	vec2 uv = monde.xz;
	vec3 r1 = texture(rides, uv * 0.055 + vec2(0.014, 0.009) * temps).xyz * 2.0 - 1.0;
	vec3 r2 = texture(rides, uv.yx * 0.021 - vec2(0.006, 0.008) * temps).xyz * 2.0 - 1.0;
	vec3 r3 = texture(rides, uv * 0.0047 + vec2(0.001, -0.0008) * temps).xyz * 2.0 - 1.0;
	vec2 ride = r1.xy * 0.24 * proche + r2.xy * 0.20 * mix(0.4, 1.0, proche) + r3.xy * 0.10;
	vec3 n_monde = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(ride.x, 0.0, ride.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_monde, 0.0)).xyz);

	// Épaisseur d'eau devant le fond.
	float fond = distance_scene(SCREEN_UV, INV_PROJECTION_MATRIX);
	float epaisseur = max(fond - recul, 0.0);
	vec2 uv_casse = SCREEN_UV + ride * 0.06 * clamp(epaisseur, 0.0, 1.0) / max(1.0, recul * 0.12);
	float fond_casse = distance_scene(uv_casse, INV_PROJECTION_MATRIX);
	if (fond_casse < recul) {
		uv_casse = SCREEN_UV;
		fond_casse = fond;
	}
	float eau = max(fond_casse - recul, 0.0);
	vec3 regard = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float verticale = eau * max(regard.y, 0.08);
	vec3 dessous = texture(ecran, uv_casse).rgb;
	// Le rouge disparaît d'abord : l'eau verdit puis bleuit avec la profondeur.
	vec3 transparence = exp(-vec3(1.1, 0.34, 0.26) * (verticale * 1.1 + eau * 0.10));
	float grandes_taches = texture(bruit, uv * 0.0016).r;
	vec3 large = mix(couleur_large, couleur_large * vec3(1.6, 1.35, 1.15), grandes_taches);
	vec3 teinte = mix(couleur_bord, large, 1.0 - exp(-verticale * 0.42));
	// Lumière à travers les crêtes.
	teinte += couleur_bord * 0.13 * smoothstep(0.1, 0.8, crete) * proche;

	// Écume : bord des plages et des coques, vaguelettes qui avancent, crêtes au large.
	float motif = texture(bruit, uv * 0.10 + ride * 0.04 + temps * 0.006).r;
	float motif2 = texture(bruit, uv * 0.037 - temps * 0.004).r;
	float souffle = 0.5 + 0.5 * sin(temps * 0.7 + motif2 * 4.0 + uv.x * 0.05);
	// Tout au bord, l'eau devient transparente et l'écume se défait : pas de ligne coupée net.
	float voile = smoothstep(0.0, 0.07, verticale);
	float rive = (1.0 - smoothstep(0.02, 0.16 + 0.14 * souffle, verticale)) * voile;
	float onde = 0.5 + 0.5 * sin(verticale * 7.0 + temps * 0.9 + motif2 * 2.0);
	float vaguelette = pow(onde, 5.0) * (1.0 - smoothstep(0.25, 1.3, verticale));
	float moutons = smoothstep(0.38, 0.72, crete) * proche;
	float ecume = smoothstep(0.62, 0.80, motif) * (vaguelette * 0.75 + moutons * 0.6);
	ecume = clamp(ecume + rive * smoothstep(0.38, 0.72, motif + rive * 0.18), 0.0, 0.92);
	ecume = max(ecume, min(ecume_sillage(uv, motif), 0.9));

	vec3 couleur_eau = mix(teinte, dessous, transparence);
	// La couleur de l'écran est déjà éclairée : on la met en émission, le reste prend la lumière du jour.
	EMISSION = dessous * transparence * (1.0 - ecume);
	ALBEDO = mix(teinte * (1.0 - transparence), vec3(0.95), ecume);
	ROUGHNESS = mix(mix(0.16, 0.06, proche), 0.8, ecume);
	SPECULAR = mix(0.5, 0.1, ecume) * voile;
	METALLIC = 0.0;
	ALPHA = 1.0;
}
