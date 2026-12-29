extends RefCounted
## Pièces de costume construites en code avec le même soin que les habits : tiges qui s'effilent, plaques à rebord,
## fourrure brin par brin, voiles froncés, cristaux taillés. Tout est en mètres ; chaque fonction rend un maillage.
## Pour coudre : habillage.gd `_poser(…, true)` (espace des maillages du corps) ou `_pres_de` (près d'un os).

const Apparence = preload("res://scripts/apparence.gd")


## Matière avec un grain fin. « grain » : force du relief.
static func matiere(c: Color, metal := 0.0, rugosite := 0.75, lueur := 0.0, grain := 0.8, taille := 9.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rugosite
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * taille
	m.normal_enabled = true
	m.normal_scale = grain
	m.normal_texture = Apparence._grain(true)
	m.albedo_texture = Apparence._grain(false)
	if lueur > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = lueur
	return m


static func _debut() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _fin(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	return st.commit()


## Tige courbe et effilée : « rayons » du premier au dernier point (interpolés).
static func tige(st: SurfaceTool, points: Array, rayon_bas: float, rayon_haut: float, cotes := 8, noueux := 0.0) -> void:
	var debut: int = st.get_meta("n", 0)
	var nb := points.size()
	for i in nb:
		var t: Vector3 = (points[mini(i + 1, nb - 1)] - points[maxi(i - 1, 0)]).normalized()
		var x := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := x.cross(t)
		var r := lerpf(rayon_bas, rayon_haut, float(i) / (nb - 1)) * (1.0 + noueux * sin(i * 2.3 + debut))
		for j in cotes:
			var a := TAU * j / cotes
			st.set_uv(Vector2(float(j) / cotes, float(i) / nb))
			st.add_vertex(points[i] + (x * cos(a) + y * sin(a)) * r * (1.0 + noueux * 0.5 * sin(a * 3.0 + i)))
	for i in nb - 1:
		for j in cotes:
			var a := debut + i * cotes + j
			var b := debut + i * cotes + (j + 1) % cotes
			for k in [a, b, a + cotes, b, b + cotes, a + cotes]:
				st.add_index(k)
	st.set_meta("n", debut + nb * cotes)


static func courbe(a: Vector3, b: Vector3, bombe: Vector3, pas := 10) -> Array:
	var points := []
	for i in pas + 1:
		var u := float(i) / pas
		points.append(a.lerp(b, u) + bombe * 4.0 * u * (1.0 - u))
	return points


## Épines, dents, cornes : pointes courbes. « liste » : [base, direction, longueur, rayon, courbure].
static func pointes(liste: Array, cotes := 8) -> ArrayMesh:
	var st := _debut()
	for p in liste:
		var bout: Vector3 = p[0] + p[1] * p[2]
		tige(st, courbe(p[0], bout, p[4], 7), p[3], p[3] * 0.04, cotes, 0.05)
	return _fin(st)


## Profil tourné autour de Y : [rayon, hauteur]… « fronce » : fonction (angle, u) → [ajout au rayon, ajout à la hauteur].
static func tour(profil: Array, cotes := 64, fronce := Callable()) -> ArrayMesh:
	var st := _debut()
	var n := profil.size()
	for i in n:
		var u := float(i) / (n - 1)
		for j in cotes + 1:
			var a := TAU * j / cotes
			var p := Vector2(profil[i][0], profil[i][1])
			if fronce.is_valid():
				var f: Array = fronce.call(a, u)
				p += Vector2(f[0], f[1])
			st.set_uv(Vector2(float(j) / cotes, u))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
	for i in n - 1:
		for j in cotes:
			var k := i * (cotes + 1) + j
			for c in [0, cotes + 1, 1, 1, cotes + 1, cotes + 2]:
				st.add_index(k + c)
	return _fin(st)


## Profil adouci : passe par les points donnés avec une courbe.
static func lisse(profil: Array, pas := 6) -> Array:
	var sortie := []
	for i in profil.size() - 1:
		var p := []
		for d in [-1, 0, 1, 2]:
			var q: Array = profil[clampi(i + d, 0, profil.size() - 1)]
			p.append(Vector2(q[0], q[1]))
		for k in pas:
			var v: Vector2 = p[1].cubic_interpolate(p[2], p[0], p[3], float(k) / pas)
			sortie.append([maxf(v.x, 0.0), v.y])
	sortie.append(profil[-1])
	return sortie


## Fourrure : des brins effilés plantés sur un maillage, couchés vers le bas.
static func fourrure(sol: ArrayMesh, nombre: int, longueur: float, large := 0.0022) -> ArrayMesh:
	var t := sol.surface_get_arrays(0)
	var pts: PackedVector3Array = t[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = t[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = t[Mesh.ARRAY_INDEX]
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 5
	var st := _debut()
	for b in nombre:
		var k := hasard.randi_range(0, ix.size() / 3 - 1) * 3
		var u := hasard.randf()
		var v := hasard.randf() * (1.0 - u)
		var p := pts[ix[k]] * (1.0 - u - v) + pts[ix[k + 1]] * u + pts[ix[k + 2]] * v
		var n := normales[ix[k]]
		var touffe := Vector3(sin(p.x * 90.0 + p.y * 40.0), 0, cos(p.z * 90.0 + p.y * 50.0)) * 0.35
		var dir := (n * 0.9 + Vector3.DOWN * 0.55 + touffe + Vector3(hasard.randfn(), hasard.randfn(), hasard.randfn()) * 0.16).normalized()
		var cote := dir.cross(n)
		cote = cote.normalized() if cote.length() > 0.01 else Vector3.RIGHT
		var l := longueur * hasard.randf_range(0.6, 1.15)
		var chute := Vector3.DOWN * l * 0.35
		var coins := [p - cote * large, p + cote * large, p + dir * l * 0.55 - cote * large * 0.8, p + dir * l * 0.55 + cote * large * 0.8, p + dir * l + chute]
		for q in coins:
			st.set_normal((n + dir * 0.5).normalized())
			st.add_vertex(q)
		for c in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
			st.add_index(b * 5 + c)
	return st.commit()


## Cristaux : prismes irréguliers à facettes nettes. « liste » : [base, direction, longueur, rayon].
static func cristaux(liste: Array) -> ArrayMesh:
	var st := _debut()
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 11
	for c in liste:
		var d: Vector3 = c[1].normalized()
		var x := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
		var y := x.cross(d)
		var bas := []
		var haut := []
		for j in 6:
			var a := TAU * (j + hasard.randf_range(-0.22, 0.22)) / 6.0
			var o: Vector3 = (x * cos(a) + y * sin(a) * 0.8) * c[3]
			bas.append(c[0] + o * 0.8)
			haut.append(c[0] + d * c[2] * hasard.randf_range(0.6, 0.8) + o * 0.82)
		var bout: Vector3 = c[0] + d * c[2] + x * c[3] * hasard.randf_range(-0.4, 0.4)
		for j in 6:
			var k := (j + 1) % 6
			for tri in [[bas[j], haut[j], bas[k]], [bas[k], haut[j], haut[k]], [haut[j], bout, haut[k]]]:
				var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
				for p in tri:
					st.set_normal(n)
					st.add_vertex(p)
	return st.commit()


## Épaulière : lames de métal qui se chevauchent, chacune avec un bourrelet au bord. Dessus de l'épaule vers +Y, extérieur vers +X.
static func epauliere(rayon: float, lames := 4) -> ArrayMesh:
	var st := _debut()
	var debut := 0
	for l in lames:
		var r := rayon * (1.0 + 0.05 * l)
		var haut := deg_to_rad(8.0 + 23.0 * l)
		var bas := haut + deg_to_rad(33.0)
		var nu := 28
		var profil := []
		for i in 9:
			var u := i / 8.0
			profil.append([lerpf(haut, bas, u), 1.0 + 0.02 * u])
		profil.append([bas + 0.02, 1.05])
		profil.append([bas + 0.05, 1.035])
		profil.append([bas + 0.03, 0.99])
		for p in profil:
			for j in nu + 1:
				var a := deg_to_rad(lerpf(-112.0, 112.0, float(j) / nu))
				var bord := 1.0 + 0.03 * smoothstep(0.93, 1.0, absf(2.0 * j / nu - 1.0))
				var rr: float = r * p[1] * bord
				st.set_uv(Vector2(float(j) / nu, p[0]))
				st.add_vertex(Vector3(sin(p[0]) * cos(a), cos(p[0]) - 0.10 * l, sin(p[0]) * sin(a) * 0.95) * rr)
		for i in profil.size() - 1:
			for j in nu:
				var k := debut + i * (nu + 1) + j
				for c in [0, 1, nu + 1, 1, nu + 2, nu + 1]:
					st.add_index(k + c)
		debut += profil.size() * (nu + 1)
	return _fin(st)


## Ruban souple (algue, lamelle, pétale) : « points » du haut vers le bas, largeur qui varie et bords ondulés.
static func rubans(liste: Array) -> ArrayMesh:
	var st := _debut()
	var debut := 0
	for r in liste:
		var points: Array = r[0]
		var cote: Vector3 = r[1]
		var large: float = r[2]
		var n := points.size()
		for i in n:
			var u := float(i) / (n - 1)
			var l := large * pow(sin(PI * clampf(0.12 + u * 0.86, 0.0, 1.0)), 0.6)
			var t: Vector3 = (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
			var devant := cote.cross(t).normalized()
			for j in 5:
				var x := j / 2.0 - 1.0
				var pli := devant * (absf(x) * 0.35 * l * sin(i * 1.7 + x * 2.0 + debut) - 0.25 * l * (1.0 - x * x))
				st.set_uv(Vector2(j / 4.0, u))
				st.add_vertex(points[i] + cote * x * l + pli)
		for i in n - 1:
			for j in 4:
				var k := debut + i * 5 + j
				for c in [0, 1, 5, 1, 6, 5]:
					st.add_index(k + c)
		debut += n * 5
	return _fin(st)


## Rose épanouie : couronnes de pétales de plus en plus ouvertes. Regarde vers +Y.
static func rose(r: float) -> ArrayMesh:
	var liste := []
	for couche in 5:
		var nb := 3 + couche
		for i in nb:
			var a := TAU * (i + couche * 0.4) / nb
			var dehors := Vector3(sin(a), 0, cos(a))
			var ouvert := couche / 4.0
			var pied := dehors * r * 0.12
			var bout := dehors * r * (0.18 + 0.85 * ouvert) + Vector3.UP * r * (0.95 - 0.55 * ouvert)
			liste.append([courbe(pied, bout, dehors * r * 0.16 + Vector3.UP * r * 0.05, 7), Vector3.UP.cross(dehors), r * (0.3 + 0.22 * ouvert)])
	return rubans(liste)
