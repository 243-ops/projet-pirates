shader_type spatial;
render_mode cull_disabled;
// Mouette dessinée en code (scripts/mouettes.gd). UV2.x = distance à l'épaule le long de l'aile (0 = corps).
// En bande (INSTANCE_CUSTOM : rayon du cercle, phase, vitesse, hauteur) l'oiseau tourne tout seul autour de l'aiguille.
uniform bool en_bande = false;
// 0 = ailes tendues, 1 = bat des ailes sans arrêt.
uniform float ardeur = 0.0;
uniform float envergure = 0.62;

void vertex() {
	float phase = en_bande ? INSTANCE_CUSTOM.y * 6.283 : NODE_POSITION_WORLD.x;
	// Quelques battements, puis elle plane.
	float bat = max(ardeur, smoothstep(0.15, 0.6, sin(TIME * 0.55 + phase * 3.0)));
	float t = TIME * mix(9.0, 13.0, ardeur) + phase * 5.0;
	float s = UV2.x / envergure;
	float leve = sin(t - s * 1.1) * bat * 0.62 + 0.16;
	VERTEX.y += UV2.x * leve - UV2.x * s * s * 0.28 * (1.0 - bat * 0.4);
	VERTEX.x *= 1.0 - 0.18 * abs(leve) * s;
	if (en_bande) {
		float sens = INSTANCE_CUSTOM.z > 0.5 ? 1.0 : -1.0;
		float r = INSTANCE_CUSTOM.x;
		float a = phase + sens * TIME * (7.5 / r);
		r += 2.6 * sin(TIME * 0.21 + phase * 2.0);
		// Elle penche vers l'intérieur du virage.
		float p = sens * (0.28 + 0.12 * sin(TIME * 0.4 + phase));
		mat3 roule = mat3(vec3(cos(p), sin(p), 0.0), vec3(-sin(p), cos(p), 0.0), vec3(0.0, 0.0, 1.0));
		float l = -a + (sens > 0.0 ? 3.14159 : 0.0);
		mat3 tourne = mat3(vec3(cos(l), 0.0, -sin(l)), vec3(0.0, 1.0, 0.0), vec3(sin(l), 0.0, cos(l)));
		mat3 m = tourne * roule;
		VERTEX = m * VERTEX + vec3(cos(a) * r, INSTANCE_CUSTOM.w + 1.3 * sin(TIME * 0.33 + phase * 4.0), sin(a) * r);
		NORMAL = m * NORMAL;
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	// Dessous des ailes : blanc, sauf le bout.
	if (!FRONT_FACING && UV2.x > 0.0) {
		c = mix(vec3(0.8), c, step(c.r, 0.1));
	}
	ALBEDO = c;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	BACKLIGHT = vec3(0.18) * step(0.001, UV2.x);
}
