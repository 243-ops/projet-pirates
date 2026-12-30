extends StaticBody3D
## Le sol sculpté d'une île à thème : plage découpée, collines, falaises, pics, bassins, volcan.
## Le nœud s'appelle « Plage » (le décor s'y pose). Tout est décrit dans RELIEFS :
## - bosses : [genre, angle, distance, rayon, hauteur] ; angle en degrés, 0 = vers le centre du monde
##   (comme dans scripts/lieux.gd). Genres : « dome », « table » (plateau à falaises), « pic »,
##   « bassin » (creux ; la hauteur est l'altitude du fond) ;
## - dunes : hauteur des dunes que le vent pousse sur toute l'île (raides sous le vent) ; haut : altitude encore accessible (3,5 sinon) ;
## - rampes : [angle1, distance1, angle2, distance2, largeur] : un chemin en pente entre deux points.
## Les hameaux, les stèles et l'arène du chef restent plats (`plats`).
## altitude(x, z) donne la hauteur du sol sans passer par la physique.

const Lieux = preload("res://scripts/lieux.gd")
const Herbe = preload("res://scripts/herbe.gd")
const Carapace = preload("res://scripts/carapace.gd")

const RELIEFS := {
	"mycelia": {"ondes": 0.7, "bosses": [["table", 215.0, 9.0, 16.5, 8.5], ["table", 285.0, 25.0, 13.0, 6.0], ["dome", 250.0, 27.0, 12.0, 4.0],
			["table", 97.0, 31.0, 9.0, 4.5], ["bassin", 180.0, 28.0, 8.0, 0.2], ["dome", 330.0, 31.0, 8.0, 2.5]],
		"rampes": [[95.0, 13.0, 200.0, 5.0, 3.0], [250.0, 13.0, 278.0, 21.0, 2.6]]},
	"marais": {"ondes": 0.5, "mares": 1.0, "bosses": [["dome", 275.0, 13.0, 12.0, 3.2], ["dome", 330.0, 30.0, 9.0, 2.2], ["table", 170.0, 32.0, 7.0, 3.5]],
		"rampes": []},
	"braisebec": {"ondes": 0.8, "volcan": true, "bosses": [["table", 318.0, 35.0, 9.0, 5.0], ["pic", 82.0, 37.0, 8.0, 9.0], ["pic", 160.0, 38.0, 8.0, 7.0]],
		"rampes": []},
	"givre": {"ondes": 0.9, "bosses": [["pic", 262.0, 14.0, 21.0, 40.0], ["pic", 300.0, 25.0, 13.0, 21.0], ["pic", 225.0, 21.0, 12.0, 17.0],
			["table", 330.0, 27.0, 10.0, 6.5], ["pic", 168.0, 31.0, 9.0, 9.0], ["bassin", 92.0, 24.0, 9.5, 0.45]],
		"rampes": [[350.0, 34.0, 333.0, 26.0, 2.6]]},
	"coques": {"ondes": 1.3, "bosses": [["dome", 255.0, 11.0, 17.0, 5.0], ["pic", 305.0, 28.0, 9.0, 13.0], ["pic", 282.0, 31.0, 7.0, 9.0], ["pic", 325.0, 31.0, 6.0, 7.0],
			["dome", 95.0, 26.0, 9.0, 2.5], ["pic", 166.0, 30.0, 6.0, 6.0]],
		"rampes": []},
	"caillou": {"ondes": 0.3, "mini": true, "graine": 9, "haut": 6.0, "bosses": [["table", 188.0, 12.5, 6.5, 4.4], ["pic", 118.0, 13.0, 3.6, 4.0], ["pic", 236.0, 13.0, 3.2, 3.4]], "rampes": []},
	"perchoir": {"ondes": 0.9, "bosses": [["dome", 62.0, 31.0, 9.0, 2.2], ["dome", 318.0, 36.0, 9.0, 2.4], ["dome", 150.0, 38.0, 8.0, 1.8]], "rampes": []},
	"sablier": {"ondes": 0.5, "dunes": 3.6, "haut": 7.0, "bosses": [["table", 46.9, 47.0, 18.0, 9.0], ["table", 18.9, 60.0, 11.0, 16.0], ["table", 316.9, 58.0, 9.0, 6.0],
			["table", 96.9, 54.0, 13.0, 13.0], ["table", 114.9, 60.0, 8.0, 7.0], ["table", 276.9, 56.0, 8.0, 10.0], ["bassin", 240.9, 40.0, 10.5, 0.15]],
		"rampes": [[72.9, 22.0, 50.9, 41.0, 2.8]]},
	# La carapace vient de scripts/carapace.gd ; le sol a des mailles plus fines (`fin`) pour dessiner ses écailles.
	"dormeuse": {"ondes": 0.45, "carapace": true, "fin": true, "graine": 12, "haut": 14.0, "bosses": [], "rampes": []},
}
var COTES := 216
var PAS := 0.9
## Altitude de l'eau dormante des mares et des bassins.
const EAU := 0.72

@export var id := "mycelia"
@export var rayon := 40.0
@export var graine := 1
var matiere: Material
var plats: Array[Vector3] = []
## Altitude où commence la couche (herbe, neige…) : la même que dans la matière.
var couche_bas := 1.4
var couche_taches := 1.0
## Centre du volcan et rayon de son cratère.
var centre_volcan := Vector2.ZERO
const CRATERE := 7.0
const VOLCAN := 29.0
const HAUT_VOLCAN := 29.0

var _bruit := FastNoiseLite.new()
var _cretes := FastNoiseLite.new()
var _bosses := []
var _rampes := []
var _fiche := {}
var _coulees: Array[float] = []
var _rayons := PackedFloat32Array()
var _hauteurs := PackedFloat32Array()


func _ready() -> void:
	_fiche = RELIEFS[id]
	graine = _fiche.get("graine", graine)
	if _fiche.has("fin"):
		COTES = 300
		PAS = 0.7
	if _fiche.has("mini"):
		COTES = 170
		PAS = 0.4
	_bruit.seed = graine
	_bruit.frequency = 0.06
	_bruit.fractal_octaves = 3
	_cretes.seed = graine + 7
	_cretes.frequency = 0.075
	_cretes.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_cretes.fractal_octaves = 4
	for b in _fiche["bosses"]:
		_bosses.append([b[0], Lieux._direction(id, b[1]) * b[2], b[3], b[4]])
	if _fiche.get("volcan", false):
		centre_volcan = Lieux._direction(id, 215.0) * 5.0
		for a in [92.0, 165.0, 282.0]:
			_coulees.append(Lieux._direction(id, a).angle())
	for r in _fiche["rampes"]:
		var a: Vector2 = Lieux._direction(id, r[0]) * r[1]
		var b: Vector2 = Lieux._direction(id, r[2]) * r[3]
		_rampes.append([a, b, r[4], _brut(a).x, _brut(b).x])
	if _fiche.has("carapace"):
		for r: Array in Carapace.MONTEES:
			var a := Carapace.ici(r[0])
			var b := Carapace.ici(r[1])
			_rampes.append([a, b, r[2], _brut(a).x, _brut(b).x])
	_construire()


## Le point d'une direction (angle comme dans RELIEFS), posé au sol, dans le repère de l'île.
func point(angle: float, distance: float) -> Vector3:
	var p: Vector2 = Lieux._direction(id, angle) * distance
	return Vector3(p.x, altitude(p.x, p.y), p.y)


## Hauteur du sol, lue dans le maillage.
func altitude(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var n := _rayons.size()
	var i := clampi(int(r / PAS), 0, n - 2)
	while i > 0 and _rayons[i] > r:
		i -= 1
	while i < n - 2 and _rayons[i + 1] < r:
		i += 1
	var t := clampf((r - _rayons[i]) / (_rayons[i + 1] - _rayons[i]), 0.0, 1.0)
	var a := fposmod(atan2(z, x) / TAU, 1.0) * COTES
	var c := int(a) % COTES
	var d := (c + 1) % COTES
	var f := a - floorf(a)
	return lerpf(lerpf(_hauteurs[i * COTES + c], _hauteurs[i * COTES + d], f),
		lerpf(_hauteurs[(i + 1) * COTES + c], _hauteurs[(i + 1) * COTES + d], f), t)


func normale(x: float, z: float) -> Vector3:
	const E := 0.6
	return Vector3(altitude(x - E, z) - altitude(x + E, z), 2.0 * E, altitude(x, z - E) - altitude(x, z + E)).normalized()


## Présence de la couche (herbe…) : même formule que scenes/world/terrain.gdshader, sans le grain.
func couche(x: float, z: float, y: float) -> float:
	return Herbe.verdure(global_position.x + x, global_position.z + z) * couche_taches + (y - couche_bas) * 0.55


## Vrai si l'on peut y marcher depuis la plage (ni pic, ni falaise, ni eau).
func accessible(x: float, z: float) -> bool:
	var y := altitude(x, z)
	return y > 0.6 and y < float(_fiche.get("haut", 3.5)) and normale(x, z).y > 0.8


func _crique(angle: float) -> float:
	var g := float(graine)
	var v := 0.5 + 0.28 * sin(angle * 3.0 + g) + 0.2 * sin(angle * 5.0 + g * 2.3) + 0.12 * sin(angle * 11.0 + g * 4.1)
	return clampf(v, 0.0, 1.0) * rayon * 0.16


static func _cote(d: float) -> float:
	# Du plateau (d < -6 m) vers le large : distance à la rive, hauteur.
	const PROFIL := [Vector2(-6, 1.0), Vector2(-4.2, 0.88), Vector2(-2.1, 0.45), Vector2(0, 0), Vector2(3, -0.55),
		Vector2(8, -1.7), Vector2(17, -4.5), Vector2(34, -12.0)]
	if d <= -6.0:
		return 1.0
	for i in PROFIL.size() - 1:
		if d <= PROFIL[i + 1].x:
			return lerpf(PROFIL[i].y, PROFIL[i + 1].y, (d - PROFIL[i].x) / (PROFIL[i + 1].x - PROFIL[i].x))
	return -12.0


## x = hauteur, y = lave (0 à 1).
func _brut(p: Vector2) -> Vector2:
	var r := p.length()
	var d := r - rayon + _crique(p.angle())
	var h := _cote(d)
	if d > 1.5:
		return Vector2(h, 0.0)
	var n := _bruit.get_noise_2d(p.x, p.y)
	var fin := _bruit.get_noise_2d(p.x * 3.1 + 50.0, p.y * 3.1)
	var relief: float = maxf(n + 0.15, 0.0) * float(_fiche["ondes"]) * 1.6
	var fond := 9.0
	var lave := 0.0
	for b in _bosses:
		var e: float = p.distance_to(b[1]) / b[2]
		if e > 1.35:
			continue
		e += n * 0.22 + fin * 0.07
		match b[0]:
			"dome":
				relief = maxf(relief, b[3] * (1.0 - smoothstep(0.0, 1.0, e)))
			"table":
				# Un plateau en deux gradins, aux bords abrupts.
				var haut := 1.0 - smoothstep(0.6, 0.76, e)
				var bas := 1.0 - smoothstep(0.84, 0.98, e)
				relief = maxf(relief, b[3] * (haut * 0.62 + bas * 0.38) + haut * n * 1.5)
			"pic":
				# Plus le pic est petit, plus ses arêtes sont serrées.
				var grain := maxf(1.0, 15.0 / float(b[2]))
				var arete := _cretes.get_noise_2d(p.x * grain, p.y * grain) * 0.5 + 0.5
				var fine := _cretes.get_noise_2d(p.x * 2.6 + 30.0, p.y * 2.6) * 0.5 + 0.5
				# Les petits pics gardent une pointe : les arêtes s'effacent vers le sommet.
				e += (0.55 - arete) * (0.35 if grain < 1.1 else 0.55 * smoothstep(0.0, 0.45, e))
				var pic: float = b[3] * (1.0 if grain < 1.1 else 1.35) * pow(maxf(1.0 - e, 0.0), 1.2 if grain < 1.1 else 1.7) * (0.62 + 0.42 * arete + 0.24 * fine)
				# Des ressauts : la roche casse par paliers.
				var palier := pic / 2.8 + n * 1.4
				pic = lerpf(pic, (floorf(palier) + smoothstep(0.25, 0.85, palier - floorf(palier)) - n * 1.4) * 2.8, 0.6 if grain < 1.1 else 0.3)
				relief = maxf(relief, pic)
			"bassin":
				fond = minf(fond, lerpf(b[3], 9.0, smoothstep(0.62, 1.1, e)))
	if _fiche.has("dunes"):
		relief += _dune(p) * float(_fiche["dunes"]) * smoothstep(rayon * 0.2, rayon * 0.34, r) * (1.0 - smoothstep(2.0, 6.0, relief))
	if not _coulees.is_empty():
		var v := _volcan(p, n)
		relief = maxf(relief, v.x)
		lave = v.y
	if _fiche.has("mares"):
		# Mares et chenaux d'eau dormante, seulement au milieu de l'île.
		var m := absf(_bruit.get_noise_2d(p.x * 0.75 + 200.0, p.y * 0.75)) * 3.4
		fond = minf(fond, lerpf(0.05, 9.0, clampf(smoothstep(1.6, 2.5, m) + smoothstep(rayon * 0.56, rayon * 0.7, r) + maxf(relief - 0.7, 0.0) * 0.5, 0.0, 1.0)))
	var plat := 1.0
	for z in plats:
		plat = minf(plat, smoothstep(z.z, z.z + 5.0, Vector2(z.x, z.y).distance_to(p)))
	relief *= smoothstep(0.0, 3.0, -d)
	h += relief * plat
	h = minf(h, lerpf(9.0, fond, plat)) if fond < 9.0 and plat > 0.0 else h
	if _fiche.has("carapace"):
		h = maxf(h, Carapace.hauteur(Carapace.dans(p)))
	return Vector2(h, lave * plat * smoothstep(-0.2, 0.3, h))


## Une dune (0 à 1) : longue pente au vent, crête vive, talus raide de l'autre côté.
func _dune(p: Vector2) -> float:
	var s := p.dot(Vector2(0.86, 0.5)) / 19.0 + _bruit.get_noise_2d(p.x * 0.42 + 90.0, p.y * 0.42) * 1.15
	var f := fposmod(s, 1.0)
	var profil := pow(f / 0.7, 1.35) if f < 0.7 else pow(1.0 - (f - 0.7) / 0.3, 1.25)
	return profil * clampf(0.62 + 1.1 * _bruit.get_noise_2d(p.x * 0.3 - 70.0, p.y * 0.3 + 40.0), 0.12, 1.0)


## Part de roche (0 à 1) : les buttes et les pics, pas les dunes.
func _roche(p: Vector2) -> float:
	var part := 0.0
	for b in _bosses:
		if b[0] in ["table", "pic"]:
			part = maxf(part, 1.0 - smoothstep(1.05, 1.25, p.distance_to(b[1]) / b[2]))
	return part


## Le cône : flancs ravinés, cratère ébréché et coulées de lave jusqu'au pied (et à la mer).
func _volcan(p: Vector2, n: float) -> Vector2:
	var q := p - centre_volcan
	var r := q.length()
	var angle := q.angle()
	var pente := clampf(1.0 - (r - CRATERE) / (VOLCAN - CRATERE + n * 5.0), 0.0, 1.0)
	var ravine := _cretes.get_noise_2d(cos(angle) * 34.0, sin(angle) * 34.0 + r * 0.25) * 0.5 + 0.5
	# Les ravines s'effacent vers la lèvre du cratère, égueulée du côté de la grande coulée.
	var h := HAUT_VOLCAN * pow(pente, 1.45) * (0.92 + 0.25 * (ravine - 0.5) * smoothstep(CRATERE * 1.2, 17.0, r)) + _cretes.get_noise_2d(p.x * 1.6, p.y * 1.6) * 1.3 * smoothstep(0.02, 0.3, pente)
	h -= (1.0 - smoothstep(CRATERE * 0.55, CRATERE * 1.25, r)) * 9.0
	var breche := angle_difference(angle, _coulees[-1]) / 0.42
	h -= (3.4 * exp(-breche * breche) + 1.1 * n) * smoothstep(3.0, 6.0, r) * (1.0 - smoothstep(9.0, 15.0, r))
	var lave := 0.0
	for i in _coulees.size():
		# Seule la dernière coulée va jusqu'à la mer.
		var fin := 60.0 if i == _coulees.size() - 1 else VOLCAN * 0.92
		if r > fin or r < CRATERE * 0.7:
			continue
		var ecart := absf(angle_difference(angle, _coulees[i] + 0.13 * sin(r * 0.33 + i * 2.0))) * r
		var largeur := lerpf(1.0, 2.1, smoothstep(CRATERE, VOLCAN, r)) * (1.0 - smoothstep(fin - 4.0, fin, r))
		var l := 1.0 - smoothstep(largeur * 0.6, largeur * 1.5, ecart)
		lave = maxf(lave, l)
		h += (1.0 - smoothstep(largeur * 1.3, largeur * 2.6, ecart)) * 0.7 * smoothstep(CRATERE, 16.0, r) - l * 0.9
	return Vector2(h, lave)


func _construire() -> void:
	var r := 0.0
	while r < rayon + 2.0:
		_rayons.append(maxf(r, 0.05))
		r += PAS
	for d in [4.0, 7.0, 11.0, 17.0, 25.0, 34.0]:
		_rayons.append(rayon + d)
	var n := _rayons.size()
	_hauteurs.resize(n * COTES)
	var laves := PackedFloat32Array()
	laves.resize(n * COTES)
	for a in COTES:
		var u := Vector2.from_angle(TAU * a / COTES)
		for i in n:
			var p := u * _rayons[i]
			var v := _brut(p)
			for rampe in _rampes:
				var long: Vector2 = rampe[1] - rampe[0]
				var t := clampf((p - rampe[0]).dot(long) / long.length_squared(), 0.0, 1.0)
				var ecart: float = p.distance_to(rampe[0] + long * t)
				v.x = lerpf(lerpf(rampe[3], rampe[4], t), v.x, smoothstep(rampe[2] * 0.55, rampe[2] * 1.5, ecart))
			_hauteurs[i * COTES + a] = v.x
			laves[i * COTES + a] = v.y
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var index := PackedInt32Array()
	for i in n:
		for a in COTES:
			var u := Vector2.from_angle(TAU * a / COTES)
			var p := u * _rayons[i]
			var h := _hauteurs[i * COTES + a]
			sommets.append(Vector3(p.x, h, p.y))
			normales.append(normale(p.x, p.y))
			var autour := 0.0
			for k in 6:
				var q := p + Vector2.from_angle(TAU * k / 6.0) * 2.2
				autour += altitude(q.x, q.y) / 6.0
			couleurs.append(Color(laves[i * COTES + a], clampf(0.62 + (h - autour) * 0.42, 0.0, 1.0), _roche(p)))
	for i in n - 1:
		for a in COTES:
			var b := (a + 1) % COTES
			var c := i * COTES
			index.append_array([c + a, c + a + COTES, c + b, c + b, c + a + COTES, c + b + COTES])
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = sommets
	tableaux[Mesh.ARRAY_NORMAL] = normales
	tableaux[Mesh.ARRAY_COLOR] = couleurs
	tableaux[Mesh.ARRAY_INDEX] = index
	var maille := ArrayMesh.new()
	maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	var vue := MeshInstance3D.new()
	vue.name = "Vue"
	vue.mesh = maille
	vue.material_override = matiere
	add_child(vue)
	var forme := CollisionShape3D.new()
	forme.shape = maille.create_trimesh_shape()
	add_child(forme)


## Lave sous un point (0 à 1), pour les brûlures.
func lave(x: float, z: float) -> float:
	return _brut(Vector2(x, z)).y if not _coulees.is_empty() else 0.0
