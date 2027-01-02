extends RefCounted
## Chênes, tilleuls et bouleaux des royaumes, dessinés en code : tronc et charpente en tuyaux d'écorce, bouquets de vraies
## feuilles scannées (assets/textures/feuillus/bouquets.webp, outils/feuillus.py) posés au bout des rameaux.
## maillage(forme) : un arbre complet (base à l'origine, 3 000 à 5 000 triangles) à répéter en grand nombre (foret_royaume.gd).

const ArbreMarais = preload("res://scripts/arbre_marais.gd")
const TEXTURES := "res://assets/polyhaven/textures/"

## hauteur, départ des branches (part), largeur du houppier, branches, rayon du tronc, taille des bouquets, feuillage, écorce.
const FORMES := {
	"chene": {"h": 9.0, "bas": 0.3, "large": 4.3, "branches": 10, "r": 0.36, "bouquet": 2.1, "teinte": Color(1.05, 0.93, 0.68), "ecorce": Color(0.95, 0.9, 0.82), "graine": 3},
	"chene_vieux": {"h": 11.0, "bas": 0.24, "large": 5.6, "branches": 12, "r": 0.52, "bouquet": 2.4, "teinte": Color(0.98, 0.86, 0.62), "ecorce": Color(0.85, 0.82, 0.75), "graine": 8},
	"tilleul": {"h": 10.5, "bas": 0.25, "large": 3.3, "branches": 13, "r": 0.3, "bouquet": 1.95, "teinte": Color(1.3, 1.1, 0.72), "ecorce": Color(0.9, 0.88, 0.85), "graine": 12},
	"bouleau": {"h": 10.0, "bas": 0.34, "large": 2.3, "branches": 13, "r": 0.17, "bouquet": 1.5, "teinte": Color(1.6, 1.28, 0.78), "ecorce": Color(2.3, 2.25, 2.1), "graine": 17},
	"jeune": {"h": 5.6, "bas": 0.22, "large": 1.9, "branches": 9, "r": 0.12, "bouquet": 1.35, "teinte": Color(1.25, 1.08, 0.7), "ecorce": Color(1.0, 0.95, 0.88), "graine": 23},
	"mort": {"h": 8.5, "bas": 0.3, "large": 3.6, "branches": 9, "r": 0.34, "bouquet": 0.0, "teinte": Color.WHITE, "ecorce": Color(1.15, 1.12, 1.08), "graine": 31},
	"mort_grand": {"h": 10.5, "bas": 0.4, "large": 3.4, "branches": 8, "r": 0.4, "bouquet": 0.0, "teinte": Color.WHITE, "ecorce": Color(1.0, 0.95, 0.9), "graine": 37},
	"buisson": {"h": 1.5, "bas": 0.05, "large": 1.0, "branches": 7, "r": 0.035, "bouquet": 0.95, "teinte": Color(0.95, 1.0, 0.62), "ecorce": Color(0.8, 0.75, 0.7), "graine": 41},
	"vigne": {"h": 1.35, "bas": 0.3, "large": 0.62, "branches": 6, "r": 0.045, "bouquet": 0.5, "teinte": Color(1.15, 0.86, 0.5), "ecorce": Color(0.7, 0.62, 0.55), "graine": 47},
	"erable": {"h": 8.5, "bas": 0.27, "large": 3.9, "branches": 11, "r": 0.28, "bouquet": 1.85, "teinte": Color(1.7, 0.66, 0.34), "ecorce": Color(0.8, 0.74, 0.7), "graine": 53},
	"cypres": {"h": 11.5, "bas": 0.06, "large": 0.75, "branches": 26, "r": 0.2, "bouquet": 1.05, "fuseau": true, "teinte": Color(0.5, 0.62, 0.42), "ecorce": Color(0.85, 0.76, 0.68), "graine": 59},
	"olivier": {"h": 4.8, "bas": 0.3, "large": 2.5, "branches": 10, "r": 0.3, "bouquet": 0.95, "teinte": Color(1.0, 1.02, 0.86), "ecorce": Color(1.1, 1.05, 1.0), "graine": 61},
}

static var _maillages := {}


static func _feuillage(teinte: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/plante.gdshader")
	m.set_shader_parameter("couleur", load("res://assets/textures/feuillus/bouquets.webp"))
	m.set_shader_parameter("teinte", Vector3(teinte.r, teinte.g, teinte.b) * 1.3)
	m.set_shader_parameter("souple", 0.005)
	m.set_shader_parameter("seuil", 0.42)
	m.set_shader_parameter("regonfle", 0.3)
	return m


static func _ecorce(teinte: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/world/plante.gdshader")
	m.set_shader_parameter("couleur", load(TEXTURES + "ecorce_couleur.jpg"))
	m.set_shader_parameter("relief", load(TEXTURES + "ecorce_normale.jpg"))
	m.set_shader_parameter("teinte", Vector3(teinte.r, teinte.g, teinte.b))
	m.set_shader_parameter("souple", 0.005)
	m.set_shader_parameter("feuille", false)
	return m


static func maillage(forme: String) -> ArrayMesh:
	if _maillages.has(forme):
		return _maillages[forme]
	var f: Dictionary = FORMES[forme]
	var de := RandomNumberGenerator.new()
	de.seed = f["graine"]
	var h: float = f["h"]
	var large: float = f["large"]
	var bois := ArbreMarais._debut()
	var feuilles := ArbreMarais._debut()
	var nu: bool = f["bouquet"] == 0.0
	var k := de.randf() * 9.0
	# Le tronc monte jusqu'aux trois quarts en ondulant un peu.
	var axe := []
	var gros := []
	for i in 9:
		var t := i / 8.0
		axe.append(Vector3(sin(t * 3.0 + k) - sin(k), 0, cos(t * 2.3 + k) - cos(k)) * h * 0.035 * t + Vector3.UP * (h * 0.78 * t - 0.25 * (1.0 - t)))
		gros.append(float(f["r"]) * lerpf(1.0, 0.16, pow(t, 0.85)))
	ArbreMarais._tuyau(bois, axe, gros, 10 if h > 3.0 else 5, 0.45, k)
	var coeur: Vector3 = ArbreMarais._sur(axe, 0.7)
	var nb: int = f["branches"]
	for i in nb + 1:
		var bout := i == nb  # la cime
		var t0 := lerpf(float(f["bas"]) / 0.78, 0.97, float(i) / nb)
		var a := i * 2.4 + de.randf_range(-0.4, 0.4)
		var d := Vector3(cos(a), 0, sin(a))
		# Houppier en œuf : le plus large au tiers.
		var u := (t0 * 0.78 - float(f["bas"])) / (0.8 - float(f["bas"]))
		var portee := large * (0.5 + 0.55 * sin(PI * clampf(u * 0.75 + 0.2, 0.0, 1.0))) * de.randf_range(0.82, 1.1) * (0.25 if bout else 1.0)
		if f.has("fuseau"):  # en flamme : large en bas, pointu en haut
			portee = large * minf(1.0, 0.45 + u * 3.0) * pow(1.0 - clampf(u, 0.0, 0.97), 0.6)
		var monte := h * lerpf(0.1, 0.22, u) * de.randf_range(0.8, 1.2)
		var o: Vector3 = ArbreMarais._sur(axe, t0)
		var pts := []
		var ray := []
		var r0 := minf(float(f["r"]) * 0.42, float(gros[mini(int(t0 * 8.0), 8)]) * 0.75)
		for j in 6:
			var t := j / 5.0
			pts.append(o + d * portee * t * 0.82 + Vector3.UP * (monte * pow(t, 0.8)) + d.cross(Vector3.UP) * sin(t * 5.0 + a) * 0.05 * portee)
			ray.append(lerpf(r0, r0 * 0.18, pow(t, 0.8)))
		ArbreMarais._tuyau(bois, pts, ray, 5 if h > 3.0 else 3, 0.0, k + i)
		for s in (5 if h > 3.0 else 3):
			var p: Vector3 = ArbreMarais._sur(pts, lerpf(0.38, 1.0, s / (4.0 if h > 3.0 else 2.0)))
			var b := a + (1.0 if s % 2 else -1.0) * de.randf_range(0.5, 1.3) * (0.1 if s == 4 else 1.0)
			var e := Vector3(cos(b), de.randf_range(0.25, 0.9), sin(b)).normalized()
			var l := portee * de.randf_range(0.22, 0.38)
			var fil := [p, p + e * l * 0.55 + Vector3.UP * l * 0.05, p + e * l]
			ArbreMarais._tuyau(bois, fil, [r0 * 0.3, r0 * 0.2, r0 * 0.06], 3, 0.0, k)
			if nu:
				for q in 2:
					var g := (e + Vector3(de.randf_range(-0.8, 0.8), de.randf_range(-0.2, 0.7), de.randf_range(-0.8, 0.8))).normalized() * l * 0.7
					ArbreMarais._tuyau(bois, [fil[1], fil[1] + g * 0.6, fil[1] + g + Vector3.UP * 0.1 * l], [r0 * 0.18, r0 * 0.12, 0.004], 3, 0.0, k)
				continue
			for q in 7:
				var c := de.randf() * TAU
				var sens := (Vector3(cos(c), de.randf_range(-0.35, 0.9), sin(c)) + e * 0.7).normalized()
				var taille: float = f["bouquet"] * de.randf_range(0.75, 1.15) * (lerpf(1.0, 0.5, clampf(u, 0.0, 1.0)) if f.has("fuseau") else 1.0)
				_bouquet(feuilles, ArbreMarais._sur(fil, de.randf_range(0.25, 0.95)), sens, taille, de.randi() % 4, coeur, de.randf() * PI)
	var m := ArrayMesh.new()
	bois.generate_normals()
	bois.generate_tangents()
	bois.index()
	bois.commit(m)
	m.surface_set_material(0, _ecorce(f["ecorce"]))
	if not nu:
		feuilles.generate_tangents()
		feuilles.index()
		feuilles.commit(m)
		m.surface_set_material(1, _feuillage(f["teinte"]))
	_maillages[forme] = m
	return m


## Une branchette : image `k` de la planche, tige en `p`, pointe vers `sens`, légèrement creusée. L'ombre du houppier est dans les normales.
static func _bouquet(st: SurfaceTool, p: Vector3, sens: Vector3, taille: float, k: int, coeur: Vector3, tour: float) -> void:
	var w := sens.cross(Vector3.UP if absf(sens.y) < 0.95 else Vector3.RIGHT).normalized().rotated(sens, tour)
	var n := sens.cross(w)
	var ou := Vector2(k % 2, k / 2) * 0.5
	var coins := []
	for c: Vector2 in [Vector2(-0.5, 1), Vector2(0, 1), Vector2(0.5, 1), Vector2(-0.5, 0), Vector2(0, 0), Vector2(0.5, 0)]:
		coins.append([p + (w * c.x + sens * c.y + n * (absf(c.x) * 0.36 - 0.1)) * taille, ou + Vector2(c.x + 0.5, 1.0 - c.y) * 0.5])
	for i in [0, 1, 4, 0, 4, 3, 1, 2, 5, 1, 5, 4]:
		var q: Vector3 = coins[i][0]
		st.set_normal(((q - coeur).normalized() + Vector3.UP * 0.25).normalized())
		st.set_uv(coins[i][1])
		st.add_vertex(q)
