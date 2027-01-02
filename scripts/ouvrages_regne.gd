extends "res://scripts/batisses_royaume.gd"
## Ce que l'on bâtit en gouvernant (scripts/regnes/<id>.gd) : école, entrepôt, serre, observatoire, kiosque, théâtre…
## Même façon de faire que batisses_royaume.gd : façade vers +Z, collisions comprises. `elever(genre, réglages)` connaît aussi
## les genres de batisses_royaume.gd et les accessoires de accessoires.gd. Ajouter un ouvrage = une fonction `_<genre>`.

const Nature := preload("res://scripts/nature.gd")
const TEINTES_FLEURS := [Color(0.62, 0.05, 0.09), Color(0.85, 0.5, 0.06), Color(0.78, 0.74, 0.64), Color(0.35, 0.14, 0.5), Color(0.75, 0.25, 0.36)]
const Feuillus := preload("res://scripts/arbre_feuillu.gd")


## Les ouvrages propres à un royaume (un fichier qui étend celui-ci).
const DESSINATEURS := ["res://scripts/ouvrages_valcendre.gd"]


static func elever(genre: String, r := {}) -> Node3D:
	var b = _dessinateur(genre)
	if b == null:
		push_error("Ouvrage inconnu : " + genre)
		return Node3D.new()
	b.call("_" + genre, r)
	var forme: ArrayMesh = b._fondre()
	if forme.get_surface_count() > 0:
		var m := MeshInstance3D.new()
		m.name = "Formes"
		m.mesh = forme
		b.racine.add_child(m)
	b.racine.add_child(b._corps)
	return b.racine


static func connait(genre: String) -> bool:
	var b = _dessinateur(genre)
	if b == null:
		return false
	b.racine.free()
	b._corps.free()
	return true


## Qui sait dessiner ce genre : ce fichier, ou celui d'un royaume (DESSINATEURS).
static func _dessinateur(genre: String):
	for chemin: String in ["res://scripts/ouvrages_regne.gd"] + DESSINATEURS:
		var b = load(chemin).new()
		if b.has_method("_" + genre):
			return b
		b.racine.free()
		b._corps.free()
	return null


# --- Morceaux communs -----------------------------------------------------------------------

func _vieux() -> Material:
	return _charpente(Color(0.5, 0.37, 0.26))


func _sombre() -> Material:
	return _charpente(Color(0.34, 0.25, 0.18))


func _laiton() -> Material:
	return _unie(Color(0.72, 0.5, 0.2), 0.32, 0.85)


func _fer_noir() -> Material:
	return _unie(Color(0.08, 0.08, 0.085), 0.55, 0.6)


static func _verre() -> StandardMaterial3D:
	if not _murs.has("verre"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.72, 0.84, 0.82, 0.22)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.06
		m.metallic_specular = 0.9
		_murs["verre"] = m
	return _murs["verre"]


## Socle de pierre qui rattrape la pente.
func _socle(l: float, p: float, h := 0.35) -> void:
	_bloc(_pierre(), Vector3(l, SOUS_SOL + h, p), Vector3(0, -SOUS_SOL, 0))
	_boite(_pierre_claire(), Vector3(l + 0.24, 0.16, p + 0.24), _ici(Vector3(0, h - 0.06, 0)))


## Triangle de mur sous le toit, à la façade (s = 1) ou à l'arrière (s = -1).
func _pignon(m: Material, l: float, h: float, y: float, z: float, s: float) -> void:
	_quad(m, [Vector3(-l * 0.5, y, z), Vector3(l * 0.5, y, z), Vector3(0.05, y + h, z), Vector3(-0.05, y + h, z)], Vector3(0, 0, s))


## Corps de bâtiment : soubassement, murs de crépi, pans de bois, pignons, toit à deux pans (faîte selon Z).
func _corps_de_logis(l: float, p: float, h: float, pente: float, mur: Material, ardoise := false, pans := true) -> void:
	_socle(l + 0.5, p + 0.5)
	_bloc(mur, Vector3(l, h, p), Vector3(0, 0.3, 0))
	_boite(_pierre(), Vector3(l + 0.16, 1.0, p + 0.16), _ici(Vector3(0, 0.75, 0)))
	var bois := _sombre()
	var haut := h + 0.3
	for s in [-1.0, 1.0]:
		_pignon(mur, l, pente, haut, s * p * 0.5, s)
		var z: float = s * (p * 0.5 + 0.05)
		for x in [-1.0, 1.0]:
			_boite(bois, Vector3(0.26, h, 0.26), _ici(Vector3(x * (l * 0.5 - 0.06), 0.3 + h * 0.5, s * (p * 0.5 - 0.06))))
			_poutre(bois, Vector3(x * (l * 0.5 + 0.35), haut - 0.12, z + s * 0.45), Vector3(0, haut + pente + 0.1, z + s * 0.45), 0.16, 0.26)
		_poutre(bois, Vector3(-l * 0.5, haut, z), Vector3(l * 0.5, haut, z), 0.16, 0.26)
		if pans:
			_poutre(bois, Vector3(0, haut, z), Vector3(0, haut + pente - 0.2, z), 0.2, 0.14)
			for x in [-1.0, 1.0]:
				_poutre(bois, Vector3(x * l * 0.27, haut, z), Vector3(x * l * 0.27, haut + pente * 0.42, z), 0.16, 0.14)
				_poutre(bois, Vector3(x * l * 0.27, haut + 0.1, z), Vector3(x * 0.1, haut + pente * 0.5, z), 0.14, 0.12)
	_toit(ardoise, l + 1.2, p + 1.2, pente * (l + 1.2) / l, _ici(Vector3(0, haut - pente * 0.6 / (l * 0.5) + 0.12, 0)))
	_poutre(bois, Vector3(0, haut + pente + 0.2, -p * 0.5 - 0.62), Vector3(0, haut + pente + 0.2, p * 0.5 + 0.62), 0.22, 0.16)


## Petite fenêtre de bois à volets ouverts, éclairée par la vitre.
func _croisee(p: Vector3, angle: float, l := 0.9, h := 1.1, volets := Color(0.2, 0.34, 0.36)) -> void:
	var t := _ici(p, Vector3(0, angle, 0))
	_boite(_vitre(), Vector3(l, h, 0.08), t)
	var bois := _vieux()
	for s in [-1.0, 1.0]:
		_boite(bois, Vector3(0.1, h + 0.16, 0.16), t * _ici(Vector3(s * l * 0.5, 0, 0.03)))
		_boite(bois, Vector3(l + 0.2, 0.1, 0.18), t * _ici(Vector3(0, s * h * 0.5, 0.04)))
		_boite(_charpente(volets), Vector3(l * 0.5, h + 0.08, 0.06), t * _ici(Vector3(s * l * 0.78, 0, 0.06)))
	_boite(bois, Vector3(0.06, h, 0.12), t)
	_boite(bois, Vector3(l, 0.06, 0.12), t)


func _marches(l: float, z: float, n := 2) -> void:
	for k in n:
		_bloc(_pierre_claire(), Vector3(l + 0.5 * k, 0.18, 0.45), Vector3(0, 0.18 * (n - 1 - k) - 0.02, z + 0.45 * k))
		_boite(_pierre(), Vector3(l + 0.5 * k, 1.4, 0.44), _ici(Vector3(0, 0.18 * (n - 1 - k) - 0.72, z + 0.45 * k)))


func _enseigne(p: Vector3, c: Color) -> void:
	_poutre(_fer_noir(), p, p + Vector3(0, 0, 1.1), 0.06, 0.06)
	_boite(_charpente(c), Vector3(0.07, 0.62, 0.8), _ici(p + Vector3(0, -0.45, 0.65)))
	for z in [0.35, 0.95]:
		_poutre(_fer_noir(), p + Vector3(0, 0, z), p + Vector3(0, -0.14, z), 0.03, 0.03)


func _plante(nom: String, p: Vector3, taille := 1.0, k := 0) -> void:
	var n := Nature.variantes(nom).size()
	Nature.poser(racine, nom, p, p.x * 3.7 + p.z * 2.3, taille, k % maxi(n, 1))


func _objet(nom: String, p: Vector3, angle := 0.0, taille := 1.0, k := 0) -> void:
	Nature.poser(racine, nom, p, angle, taille, k % maxi(Nature.variantes(nom).size(), 1))


func _feuillu(forme: String, p: Vector3, taille := 1.0, tour := 0.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Feuillus.maillage(forme)
	m.position = p
	m.scale = Vector3.ONE * taille
	m.rotation.y = tour
	racine.add_child(m)
	_solide_rond(0.25, 2.5, p)


# --- Le chantier du premier jour --------------------------------------------------------------

## Échafaudage, tas de pierres, treuil : ce que l'on voit le jour de la décision.
func _echafaudage(r: Dictionary) -> void:
	var d: float = clampf(r.get("rayon", 6.0) * 0.5, 2.2, 4.2)
	var bois := _vieux()
	var clair := _charpente(Color(0.72, 0.56, 0.38))
	_bloc(_pierre(), Vector3(d * 2.0 - 0.8, 3.0 + 1.1, 0.6), Vector3(0, -3.0, -d + 0.8))
	_bloc(_pierre(), Vector3(0.6, 3.0 + 0.7, d * 2.0 - 1.6), Vector3(-d + 0.7, -3.0, 0))
	_bloc(_pierre(), Vector3(0.6, 3.0 + 1.5, d), Vector3(d - 0.7, -3.0, -d * 0.4))
	for x in [-d, 0.0, d]:
		for z in [-d, -d + 1.5]:
			_poutre(bois, Vector3(x, -1.0, z), Vector3(x + 0.05, 5.4, z), 0.13, 0.13)
		_poutre(bois, Vector3(x, 2.0, -d - 0.2), Vector3(x, 2.0, -d + 1.7), 0.1, 0.1)
		_poutre(bois, Vector3(x, 4.1, -d - 0.2), Vector3(x, 4.1, -d + 1.7), 0.1, 0.1)
	for y in [2.0, 4.1]:
		for z in [-d, -d + 1.5]:
			_poutre(bois, Vector3(-d - 0.4, y - 0.1, z), Vector3(d + 0.4, y - 0.1, z), 0.1, 0.1)
		for k in 5:
			_boite(clair, Vector3(d * 2.0 + 0.5, 0.05, 0.26), _ici(Vector3(0.04 * k, y + 0.08, -d + 0.15 + 0.29 * k)))
	_poutre(bois, Vector3(-d, 0.1, -d + 1.55), Vector3(0, 4.0, -d + 1.55), 0.08, 0.08)
	_poutre(bois, Vector3(d, 0.1, -d + 1.55), Vector3(0, 4.0, -d + 1.55), 0.08, 0.08)
	# Échelle, treuil et sa charge.
	for s in [0.0, 0.5]:
		_poutre(clair, Vector3(d * 0.5 + s, 0, -d + 2.6), Vector3(d * 0.5 + s, 4.6, -d + 1.65), 0.07, 0.07)
	for k in 11:
		var t := (k + 0.5) / 11.0
		_poutre(clair, Vector3(d * 0.5, 4.6 * t, -d + 2.6 - 0.95 * t), Vector3(d * 0.5 + 0.5, 4.6 * t, -d + 2.6 - 0.95 * t), 0.05, 0.05)
	_poutre(bois, Vector3(-d * 0.5, 5.3, -d + 0.4), Vector3(-d * 0.5, 5.9, -d + 3.2), 0.14, 0.14)
	_cordage(Vector3(-d * 0.5, 5.85, -d + 3.1), Vector3(-d * 0.5, 2.1, -d + 3.1), 0.025)
	_boite(_pierre_claire(), Vector3(0.8, 0.5, 0.5), _ici(Vector3(-d * 0.5, 1.85, -d + 3.1), Vector3(0, 0.4, 0)))
	var h := RandomNumberGenerator.new()
	h.seed = 12
	for k in 14:
		var p := Vector3(h.randf_range(-1.1, 1.1), 0.18 + 0.34 * int(k / 6.0), h.randf_range(-0.7, 0.7)) + Vector3(d * 0.45, 0, d * 0.5)
		_boite(_pierre_claire(), Vector3(0.62, 0.34, 0.42), _ici(p, Vector3(0, h.randf_range(-0.5, 0.5), 0)))
	for k in 8:
		_poutre(clair, Vector3(-d * 0.9, 0.12 + 0.14 * int(k / 4.0), d * 0.3 + 0.26 * (k % 4)), Vector3(d * 0.05, 0.12 + 0.14 * int(k / 4.0), d * 0.34 + 0.26 * (k % 4)), 0.22, 0.12)
	_objet("wooden_bucket_01", Vector3(d * 0.1, 0, d * 0.75), 0.6, 1.0)
	_objet("sledgehammer_01", Vector3(-d * 0.3, 0.42, d * 0.5), 1.1, 1.0)


# --- Les quais --------------------------------------------------------------------------------

## Halle ouverte sur poteaux : la criée.
func _hangar(r: Dictionary) -> void:
	var l: float = r.get("l", 9.0)
	var p: float = r.get("p", 6.0)
	var bois := _vieux()
	_bloc(_pierre(), Vector3(l + 0.6, SOUS_SOL + 0.05, p + 0.6), Vector3(0, -SOUS_SOL, 0))
	for x in [-0.5, -0.17, 0.17, 0.5]:
		for z in [-0.5, 0.5]:
			_bloc(bois, Vector3(0.26, 3.2, 0.26), Vector3(x * l, 0, z * p))
			_poutre(bois, Vector3(x * l, 2.3, z * p), Vector3(x * l, 3.1, z * p * 0.72), 0.14, 0.14)
		_poutre(bois, Vector3(x * l, 3.2, -p * 0.56), Vector3(x * l, 3.2, p * 0.56), 0.2, 0.22)
		_poutre(bois, Vector3(x * l, 3.2, 0), Vector3(x * l, 5.1, 0), 0.16, 0.16)
	for z in [-0.5, 0.5]:
		_poutre(bois, Vector3(-l * 0.55, 3.35, z * p), Vector3(l * 0.55, 3.35, z * p), 0.2, 0.2)
	_toit(false, p + 1.6, l + 1.4, 2.1, _ici(Vector3(0, 3.35, 0), Vector3(0, PI * 0.5, 0)))
	# Poissons pendus à sécher et bacs pleins.
	var peau := _unie(Color(0.42, 0.47, 0.5), 0.35, 0.35)
	for k in 13:
		var x := -l * 0.42 + l * 0.07 * k
		_cordage(Vector3(x, 3.1, -p * 0.5), Vector3(x, 2.55, -p * 0.5), 0.01)
		_tube(peau, Vector3(x, 2.58, -p * 0.5), Vector3(x, 2.3, -p * 0.5), 0.02, 0.085, 6)
		_tube(peau, Vector3(x, 2.3, -p * 0.5), Vector3(x, 1.96, -p * 0.5), 0.085, 0.02, 6)
	for k in 4:
		_objet("wooden_crate_01", Vector3(-l * 0.36 + k * 0.95, 0.05, -p * 0.28), 0.1 * k, 1.0)
	_enseigne(Vector3(l * 0.5, 3.0, p * 0.5), Color(0.2, 0.36, 0.42))


## Grand entrepôt à deux battants. Réglages : "garde" (caserne), "fete" (fanions, lampions), "miel" (tonneaux, cuve de cuivre).
func _entrepot(r: Dictionary) -> void:
	var mur := _crepi(Color(1.02, 0.96, 0.86)) if not r.has("garde") else _pierre_claire()
	_corps_de_logis(8.4, 10.0, 4.0, 3.5, mur, r.has("garde"), not r.has("garde"))
	_porte(Vector3(0, 0.3, 5.08), 0.0, 2.9, 3.3)
	_marches(3.4, 5.5, 2)
	var volets := Color(0.45, 0.16, 0.12) if r.has("garde") else (Color(0.55, 0.38, 0.12) if r.has("miel") else Color(0.2, 0.34, 0.36))
	for s in [-1.0, 1.0]:
		for z in [-3.0, 0.0, 3.0]:
			_croisee(Vector3(s * 4.24, 2.6, z), s * PI * 0.5, 0.9, 1.1, volets)
		_croisee(Vector3(s * 2.9, 2.7, 5.06), 0.0, 0.8, 1.1, volets)
	_croisee(Vector3(0, 5.5, 5.1), 0.0, 1.0, 1.1, volets)
	# Poutre de levage au pignon.
	_poutre(_sombre(), Vector3(0, 6.9, 4.6), Vector3(0, 6.9, 7.0), 0.2, 0.24)
	_cordage(Vector3(0, 6.8, 6.8), Vector3(0, 4.9, 6.8), 0.025)
	if r.has("garde"):
		_banniere(Vector3(-1.95, 4.0, 5.1), 0.0, 0.9, 2.2)
		_banniere(Vector3(1.95, 4.0, 5.1), 0.0, 0.9, 2.2)
		_oriflamme(Vector3(0, 7.9, 4.2), 3.2, 1.8)
		_poutre(_sombre(), Vector3(-5.6, 1.1, 2.0), Vector3(-5.6, 1.1, 5.0), 0.1, 0.1)
		for z in [2.0, 5.0]:
			_poutre(_sombre(), Vector3(-5.6, -0.3, z), Vector3(-5.6, 1.15, z), 0.12, 0.12)
		for k in 6:
			_poutre(_vieux(), Vector3(-5.3, 0, 2.2 + 0.5 * k), Vector3(-5.68, 2.4, 2.2 + 0.5 * k), 0.05, 0.05)
			_tour(_fer_noir(), [Vector2(0.05, 0), Vector2(0.07, 0.08), Vector2(0, 0.34)], _ici(Vector3(-5.68, 2.38, 2.2 + 0.5 * k)), 6)
	elif r.has("fete"):
		_lampions(Vector3(-4.4, 4.2, 5.4), Vector3(4.4, 4.2, 5.4), 9)
		_lampions(Vector3(-4.4, 4.2, 5.4), Vector3(-5.4, 2.8, 9.4), 6)
		_lampions(Vector3(4.4, 4.2, 5.4), Vector3(5.4, 2.8, 9.4), 6)
		for s in [-1.0, 1.0]:
			_poutre(_vieux(), Vector3(s * 5.4, -0.6, 9.4), Vector3(s * 5.4, 3.0, 9.4), 0.14, 0.14)
			_objet("wooden_table_02", Vector3(s * 3.6, 0, 7.6), PI * 0.5, 1.0)
		_objet("wine_barrel_01", Vector3(-2.7, 0.0, 6.4), 0.3, 1.0)
	elif r.has("miel"):
		for k in 3:
			_objet("wine_barrel_01", Vector3(-3.4 + 0.95 * k, 0.0, 6.2), 0.5 * k, 1.0)
		_tour(_unie(Color(0.72, 0.34, 0.16), 0.3, 0.9), [Vector2(0.5, 0.35), Vector2(0.95, 0.7), Vector2(1.0, 1.5), Vector2(0.7, 2.0), Vector2(0.24, 2.3), Vector2(0.16, 2.9), Vector2(0.0, 2.95)], _ici(Vector3(3.2, 0, 6.6)), 18)
		_solide_rond(1.0, 2.2, Vector3(3.2, 0, 6.6))
		for k in 4:
			_bloc(_pierre(), Vector3(0.3, 0.45, 0.3), Vector3(3.2 + cos(k * PI * 0.5) * 0.7, 0, 6.6 + sin(k * PI * 0.5) * 0.7))
	else:
		for k in 5:
			_objet("wooden_crate_0%d" % (1 + k % 2), Vector3(-3.6 + 0.85 * (k % 3), 0.62 * int(k / 3.0), 6.2), 0.14 * k, 1.0)
		_objet("wooden_barrels_01", Vector3(3.3, 0, 6.2), 0.4, 1.0)
	_enseigne(Vector3(2.2, 3.9, 5.1), volets)


## Guirlande de lampions de papier entre deux points.
func _lampions(a: Vector3, b: Vector3, n: int) -> void:
	_cordage(a, b, 0.015, 0.6)
	var couleurs := [Color(1.0, 0.45, 0.2), Color(1.0, 0.75, 0.3), Color(0.9, 0.3, 0.3)]
	for k in n:
		var t := (k + 0.5) / n
		var p := a.lerp(b, t) - Vector3.UP * (0.6 * 4.0 * t * (1.0 - t) + 0.24)
		_tour(_unie(couleurs[k % 3], 0.8, 0.0, 1.1), [Vector2(0.05, -0.16), Vector2(0.15, -0.06), Vector2(0.15, 0.06), Vector2(0.05, 0.16)], _ici(p), 8)


## Cale de construction : un navire en charpente entre ses étais.
func _cale_navire(_r: Dictionary) -> void:
	var bois := _vieux()
	var clair := _charpente(Color(0.74, 0.57, 0.38))
	_bloc(_pierre(), Vector3(7.0, SOUS_SOL, 15.0), Vector3(0, -SOUS_SOL + 0.02, 0))
	for k in 9:
		_bloc(bois, Vector3(3.4, 0.34, 0.34), Vector3(0, 0.02, -6.4 + 1.6 * k), 0.0, false)
	_poutre(clair, Vector3(0, 0.75, -6.4), Vector3(0, 0.75, 6.2), 0.34, 0.5)
	_poutre(clair, Vector3(0, 0.75, 6.2), Vector3(0, 4.3, 7.6), 0.34, 0.4)
	_poutre(clair, Vector3(0, 0.75, -6.4), Vector3(0, 4.0, -6.9), 0.34, 0.4)
	# Membrures : des arcs dont la largeur suit la coque.
	for k in 15:
		var z := -6.2 + 0.86 * k
		var u := (z + 0.4) / 6.9
		var large := 2.45 * sqrt(maxf(0.04, 1.0 - u * u * 0.92))
		for s in [-1.0, 1.0]:
			var avant := Vector3(0, 0.95, z)
			for j in 6:
				var t := (j + 1) / 6.0
				var p := Vector3(s * large * sin(t * PI * 0.5) * (1.0 - 0.06 * t), 0.95 + 3.0 * t * t * (0.9 + 0.12 * u * u) + 0.25 * t, z)
				_poutre(clair, avant, p, 0.15, 0.17)
				avant = p
	# Bordé : les premières virures sont posées, en bas.
	for j in 4:
		var t := 0.2 + 0.13 * j
		for s in [-1.0, 1.0]:
			var avant := Vector3.ZERO
			for k in 15:
				var z := -6.2 + 0.86 * k
				var u := (z + 0.4) / 6.9
				var large := 2.45 * sqrt(maxf(0.04, 1.0 - u * u * 0.92))
				var p := Vector3(s * (large * sin(t * PI * 0.5) + 0.1), 0.95 + 3.0 * t * t * (0.9 + 0.12 * u * u) + 0.25 * t, z)
				if k > 0:
					_poutre(bois, avant, p, 0.07, 0.3)
				avant = p
	for k in 5:
		for s in [-1.0, 1.0]:
			_poutre(bois, Vector3(s * 4.0, 0.0, -5.0 + 2.5 * k), Vector3(s * 2.1, 2.8, -5.0 + 2.5 * k), 0.15, 0.15)
	_solide(Vector3(4.6, 4.2, 13.5), _ici(Vector3(0, 2.1, 0)))
	_objet("bench_vice_01", Vector3(-4.6, 0, 4.6), PI * 0.5, 1.0)
	for k in 6:
		_poutre(clair, Vector3(4.2 + 0.24 * (k % 3), 0.1 + 0.14 * int(k / 3.0), -5.5), Vector3(4.3 + 0.24 * (k % 3), 0.1 + 0.14 * int(k / 3.0), -0.8), 0.2, 0.12)
	_objet("wooden_barrels_01", Vector3(-4.6, 0, 1.0), 0.8, 1.0)


## Parapet en demi-lune, quatre canons pointés vers +Z.
func _batterie(_r: Dictionary) -> void:
	_bloc(_pierre(), Vector3(12.4, SOUS_SOL + 0.5, 6.0), Vector3(0, -SOUS_SOL, 0))
	for k in 5:
		_bloc(_pierre(), Vector3(1.5, 1.7, 1.1), Vector3(-5.4 + 2.7 * k, 0.5, 2.5))
		_boite(_pierre_claire(), Vector3(1.66, 0.18, 1.26), _ici(Vector3(-5.4 + 2.7 * k, 2.28, 2.5)))
	for s in [-1.0, 1.0]:
		_bloc(_pierre(), Vector3(0.9, 1.7, 4.0), Vector3(s * 5.75, 0.5, 0.2))
	_bloc(_pierre(), Vector3(12.0, 0.6, 1.0), Vector3(0, 0.5, 2.5))
	var fonte := _unie(Color(0.07, 0.072, 0.078), 0.42, 0.75)
	var affut := _charpente(Color(0.42, 0.26, 0.17))
	for k in 4:
		var x := -4.05 + 2.7 * k
		for s in [-1.0, 1.0]:
			_boite(affut, Vector3(0.14, 0.5, 1.5), _ici(Vector3(x + s * 0.32, 0.98, 0.8), Vector3(0.06, 0, 0)))
			for z in [0.3, 1.25]:
				_tube(affut, Vector3(x + s * 0.4, 0.72, z), Vector3(x + s * 0.54, 0.72, z), 0.22, 0.22, 12)
		_tube(fonte, Vector3(x, 1.28, -0.1), Vector3(x, 1.34, 1.1), 0.26, 0.21, 14)
		_tube(fonte, Vector3(x, 1.34, 1.1), Vector3(x, 1.42, 2.7), 0.2, 0.15, 14)
		_tube(fonte, Vector3(x, 1.41, 2.5), Vector3(x, 1.42, 2.72), 0.2, 0.2, 14)
		_tour(fonte, [Vector2(0, -0.09), Vector2(0.1, 0), Vector2(0, 0.09)], _ici(Vector3(x, 1.27, -0.24)), 8)
		_solide(Vector3(0.9, 1.2, 2.2), _ici(Vector3(x, 1.0, 1.0)))
		for j in 6:
			_tour(fonte, [Vector2(0, -0.11), Vector2(0.08, -0.08), Vector2(0.11, 0), Vector2(0.08, 0.08), Vector2(0, 0.11)], _ici(Vector3(x + 0.9 + 0.22 * (j % 3) - 0.11 * int(j / 3.0), 0.61 + 0.18 * int(j / 3.0), 1.7)), 8)
	_marches(3.0, -3.2, 1)
	_oriflamme(Vector3(-5.3, 0.5, -2.4), 6.0, 2.0)
	_objet("wine_barrel_01", Vector3(4.9, 0.5, -2.0), 0.3, 0.9)


# --- Port-Orvel et le château --------------------------------------------------------------------

## Maison d'école : grandes fenêtres, perron, et un clocheton si "cloche".
func _ecole(r: Dictionary) -> void:
	_corps_de_logis(7.2, 9.6, 3.9, 3.0, _crepi(Color(1.22, 1.12, 0.92)) if r.get("cloche", true) else _crepi(Color(0.95, 1.06, 1.1)), not r.get("cloche", true))
	_porte(Vector3(0, 0.3, 4.88), 0.0, 1.6, 2.7)
	_marches(2.4, 5.3, 2)
	for s in [-1.0, 1.0]:
		for z in [-3.1, 0.0, 3.1]:
			_croisee(Vector3(s * 3.64, 2.35, z), s * PI * 0.5, 1.3, 1.9, Color(0.16, 0.3, 0.2) if r.get("cloche", true) else Color(0.14, 0.24, 0.4))
		_croisee(Vector3(s * 2.3, 2.35, 4.86), 0.0, 0.9, 1.6, Color(0.16, 0.3, 0.2))
	if r.get("cloche", true):
		for x in [-0.6, 0.6]:
			for z in [2.0, 3.2]:
				_poutre(_vieux(), Vector3(x, 6.0, z), Vector3(x, 8.9, z), 0.16, 0.16)
		_boite(_vieux(), Vector3(1.6, 0.9, 1.6), _ici(Vector3(0, 6.9, 2.6)))
		_toit(false, 2.0, 2.0, 1.4, _ici(Vector3(0, 8.9, 2.6)), 0.95)
		_tour(_laiton(), [Vector2(0.34, -0.5), Vector2(0.28, -0.38), Vector2(0.2, -0.1), Vector2(0.12, 0.04), Vector2(0, 0.06)], _ici(Vector3(0, 8.55, 2.6)), 14)
		_objet("painted_wooden_bench", Vector3(-4.6, 0, 1.4), -PI * 0.5, 1.0)
	else:
		# Girouette en forme de navire, et un globe au-dessus de la porte.
		_poutre(_fer_noir(), Vector3(0, 7.3, 3.4), Vector3(0, 9.2, 3.4), 0.06, 0.06)
		_tour(_laiton(), [Vector2(0, -0.34), Vector2(0.24, -0.24), Vector2(0.34, 0), Vector2(0.24, 0.24), Vector2(0, 0.34)], _ici(Vector3(0, 8.9, 3.4)), 14)
		_objet("painted_wooden_bench", Vector3(-3.0, 0, 6.3), PI, 1.0)


## Gradins de pierre en demi-cercle et scène de bois sous une voile.
func _theatre(_r: Dictionary) -> void:
	for k in 4:
		var rr := 4.0 + 1.1 * k
		for j in 12:
			var a := -PI * 0.5 + PI * (j + 0.5) / 12.0
			var p := Vector3(sin(a) * rr, 0, cos(a) * rr)
			_bloc(_pierre_claire(), Vector3(rr * PI / 12.0 + 0.1, 1.5 + 0.42 * (k + 1), 1.1), p - Vector3.UP * 1.5, a)
			_boite(_pierre(), Vector3(rr * PI / 12.0 + 0.1, 0.07, 0.32), _ici(p + Vector3(-sin(a) * 0.4, 0.42 * (k + 1) + 0.02, -cos(a) * 0.4), Vector3(0, a, 0)))
	var bois := _charpente(Color(0.66, 0.48, 0.32))
	for k in 12:
		_boite(bois, Vector3(6.6, 0.12, 0.3), _ici(Vector3(0, 0.84, -4.4 + 0.31 * k)))
	_bloc(_sombre(), Vector3(6.4, 2.0, 3.5), Vector3(0, -1.2, -2.7))
	for s in [-1.0, 1.0]:
		_poutre(_vieux(), Vector3(s * 3.2, -0.5, -4.3), Vector3(s * 3.2, 5.6, -4.3), 0.2, 0.2)
		_poutre(_vieux(), Vector3(s * 3.2, -0.5, -1.0), Vector3(s * 3.2, 4.8, -1.0), 0.2, 0.2)
		# Rideau en plis.
		for k in 7:
			var x: float = s * (3.1 - 0.2 * k)
			_tour(_drap(Color(0.42, 0.06, 0.07)), [Vector2(0.15, 0.9), Vector2(0.12, 2.4), Vector2(0.1, 4.6)], _ici(Vector3(x, 0, -1.02 + 0.07 * (k % 2))), 8)
	_poutre(_vieux(), Vector3(-3.4, 4.75, -1.0), Vector3(3.4, 4.75, -1.0), 0.2, 0.24)
	_quad(_drap(Color(0.86, 0.79, 0.62)), [Vector3(-3.5, 4.8, -0.8), Vector3(3.5, 4.8, -0.8), Vector3(3.4, 5.6, -4.5), Vector3(-3.4, 5.6, -4.5)], Vector3.UP)
	_quad(_drap(Color(0.2, 0.3, 0.42)), [Vector3(-3.2, 0.9, -4.3), Vector3(3.2, 0.9, -4.3), Vector3(3.2, 5.5, -4.3), Vector3(-3.2, 5.5, -4.3)], Vector3.BACK)
	_tour(_unie(Color(0.96, 0.8, 0.4), 0.8, 0.0), [Vector2(0, 0), Vector2(0.9, 0.01), Vector2(0.9, 0.05), Vector2(0, 0.06)], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.4, 4.0, -4.24)), 20)
	_lampions(Vector3(-3.2, 4.6, -1.0), Vector3(3.2, 4.6, -1.0), 9)


## Ta statue : ton pirate, taillé dans la pierre sur un haut piédestal (scripts/statue_regne.gd).
func _statue(_r: Dictionary) -> void:
	for k in 3:
		_bloc(_pierre() if k == 0 else _pierre_claire(), Vector3(5.2 - 1.1 * k, 2.0 if k == 0 else 0.3, 5.2 - 1.1 * k), Vector3(0, -1.7 if k == 0 else 0.3 * k, 0))
	_bloc(_pierre_claire(), Vector3(1.9, 2.1, 1.9), Vector3(0, 0.9, 0))
	for y in [0.98, 2.95]:
		_boite(_pierre(), Vector3(2.3, 0.22, 2.3), _ici(Vector3(0, y, 0)))
	_boite(_laiton(), Vector3(1.2, 0.6, 0.06), _ici(Vector3(0, 2.0, 0.98)))
	var s := Node3D.new()
	s.name = "Statue"
	s.set_script(load("res://scripts/statue_regne.gd"))
	s.position.y = 3.06
	racine.add_child(s)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		for j in 5:
			_plante("flower_gazania", Vector3(sin(a) * 2.75 + 0.3 * cos(j * 1.3), 0, cos(a) * 2.75 + 0.3 * sin(j * 1.9)), 2.2, j)


## Parterres bordés de buis, allées, rosiers ; "fontaine" = bassin au milieu.
func _jardin(r: Dictionary) -> void:
	var l: float = r.get("l", 12.0)
	var p: float = r.get("p", 10.0)
	var h := RandomNumberGenerator.new()
	h.seed = 31
	var terre := _unie(Color(0.13, 0.085, 0.055), 1.0, 0.0)
	var buis := _unie(Color(0.075, 0.15, 0.05), 0.95, 0.0)
	var eau: bool = r.get("fontaine", false)
	var parts := [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)] if eau else [Vector2.ZERO]
	for q: Vector2 in parts:
		var c := Vector3(q.x * l * 0.27, 0, q.y * p * 0.27)
		var t := Vector2(l * 0.4, p * 0.4) if eau else Vector2(l, p)
		_bloc(_pierre_claire(), Vector3(t.x + 0.3, 1.3, t.y + 0.3), c + Vector3.DOWN * 1.12, 0.0, false)
		_boite(terre, Vector3(t.x, 0.3, t.y), _ici(c + Vector3.UP * 0.08))
		for k in int((t.x + t.y) * 3.2):
			var u := fposmod(k / ((t.x + t.y) * 3.2), 1.0) * 2.0 * (t.x + t.y)
			var b := Vector3.ZERO
			if u < t.x: b = Vector3(u - t.x * 0.5, 0, -t.y * 0.5)
			elif u < t.x + t.y: b = Vector3(t.x * 0.5, 0, u - t.x - t.y * 0.5)
			elif u < 2.0 * t.x + t.y: b = Vector3(u - 1.5 * t.x - t.y, 0, t.y * 0.5)
			else: b = Vector3(-t.x * 0.5, 0, u - 2.0 * t.x - 1.5 * t.y)
			_tour(buis, [Vector2(0.14, 0.1), Vector2(0.24, 0.28), Vector2(0.21, 0.46), Vector2(0.0, 0.56)], _ici(c + b + Vector3(h.randf_range(-0.03, 0.03), 0, 0), Vector3(0, h.randf() * TAU, 0)), 7)
		for k in int(t.x * t.y * 2.6):
			_touffe(c + Vector3(h.randf_range(-0.43, 0.43) * t.x, 0.2, h.randf_range(-0.43, 0.43) * t.y), h, TEINTES_FLEURS[(k % 2 + int(q.x + q.y * 2.0) + 4) % TEINTES_FLEURS.size()])
		for k in int(t.x * t.y * 0.5):
			var b := Vector3(h.randf_range(-0.42, 0.42) * t.x, 0.2, h.randf_range(-0.42, 0.42) * t.y)
			_plante(["flower_gazania", "celandine_01", "flower_empodium", "periwinkle_plant"][(k + int(q.x + q.y * 2.0) + 4) % 4], c + b, h.randf_range(1.8, 2.6), k)
		if eau:
			_plante("searsia_lucida", c + Vector3.UP * 0.2, 0.55, 0)
	if eau:
		_bloc(_pierre(), Vector3(l * 0.16, 1.5, p), Vector3(0, -1.46, 0), 0.0, false)
		_bloc(_pierre(), Vector3(l, 1.5, p * 0.17), Vector3(0, -1.45, 0), 0.0, false)
		_bassin(Vector3.ZERO, 1.7)
		for s in [-1.0, 1.0]:
			_objet("painted_wooden_bench", Vector3(s * l * 0.47, 0.05, 0), -s * PI * 0.5, 1.0)


## Touffe de feuilles et ses fleurs en boutons ronds.
func _touffe(p: Vector3, h: RandomNumberGenerator, c: Color) -> void:
	var r := h.randf_range(0.16, 0.26)
	_tour(_unie(Color(0.1, 0.2, 0.06), 0.95, 0.0), [Vector2(r * 0.6, -0.05), Vector2(r, 0.1), Vector2(r * 0.7, 0.22), Vector2(0, 0.28)], _ici(p), 6)
	for k in 7:
		var a := h.randf() * TAU
		var d := h.randf_range(0.0, r)
		_tour(_unie(c, 0.8, 0.0), [Vector2(0, -0.03), Vector2(0.05, 0.0), Vector2(0.035, 0.04), Vector2(0, 0.03)], _ici(p + Vector3(sin(a) * d, 0.32 - d * 0.5, cos(a) * d)), 5)


func _bassin(p: Vector3, r: float) -> void:
	_tour(_pierre_claire(), [Vector2(r + 0.1, -1.0), Vector2(r + 0.1, 0.35), Vector2(r + 0.22, 0.42), Vector2(r + 0.22, 0.56), Vector2(r - 0.12, 0.56), Vector2(r - 0.12, 0.1), Vector2(0.3, 0.1), Vector2(0.22, 1.2), Vector2(0.75, 1.5), Vector2(0.8, 1.6), Vector2(0.1, 1.5), Vector2(0.08, 1.95), Vector2(0, 2.0)], _ici(p), 24)
	_tour(_unie(Color(0.05, 0.16, 0.17), 0.04, 0.1), [Vector2(r - 0.1, 0.42), Vector2(0.0, 0.43)], _ici(p), 24)
	_tour(_unie(Color(0.05, 0.16, 0.17), 0.04, 0.1), [Vector2(0.76, 1.56), Vector2(0.0, 1.57)], _ici(p), 16)
	_solide_rond(r + 0.2, 0.6, p)


## Grande cage ajourée coiffée d'un bulbe de laiton, et son pigeonnier de pierre.
func _voliere(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(3.1, -SOUS_SOL), Vector2(3.0, 0.5), Vector2(2.8, 0.62), Vector2(0, 0.62)], Transform3D(), 24)
	_solide_rond(3.0, SOUS_SOL + 0.6, Vector3.DOWN * SOUS_SOL)
	var laiton := _laiton()
	for k in 24:
		var a := TAU * k / 24.0
		var o := Vector3(sin(a), 0, cos(a))
		_tube(laiton, o * 2.5 + Vector3.UP * 0.6, o * 2.5 + Vector3.UP * 4.2, 0.035, 0.035, 5)
		var avant := o * 2.5 + Vector3.UP * 4.2
		for j in 6:
			var t := (j + 1) / 6.0 * PI * 0.5
			var b := o * 2.5 * cos(t) + Vector3.UP * (4.2 + 2.2 * sin(t))
			_tube(laiton, avant, b, 0.035, 0.03, 5)
			avant = b
	for y in [0.75, 2.4, 4.2]:
		_tour(laiton, [Vector2(2.44, y - 0.05), Vector2(2.58, y - 0.05), Vector2(2.58, y + 0.05), Vector2(2.44, y + 0.05)], Transform3D(), 24)
	_tour(laiton, [Vector2(0.3, 6.3), Vector2(0.36, 6.5), Vector2(0.1, 6.8), Vector2(0.04, 7.5), Vector2(0, 7.6)], Transform3D(), 10)
	_solide_rond(2.55, 5.0, Vector3.UP * 0.6)
	# Un vieil arbre mort où perchent les messagers.
	var bois := _sombre()
	_tube(bois, Vector3(0, 0.6, 0), Vector3(0.1, 3.0, 0.1), 0.18, 0.11, 7)
	for b in [[Vector3(0, 1.8, 0), Vector3(1.4, 2.7, 0.4)], [Vector3(0.05, 2.3, 0), Vector3(-1.3, 3.3, 0.5)], [Vector3(0.1, 2.9, 0.1), Vector3(0.5, 4.3, -1.0)], [Vector3(0.1, 2.6, 0), Vector3(-0.6, 3.7, -1.2)]]:
		_tube(bois, b[0], b[1], 0.08, 0.035, 6)
		_oiseau(b[0].lerp(b[1], 0.86) + Vector3.UP * 0.1, b[1].x * 2.0)
	_porte(Vector3(0, 0.6, 2.6), 0.0, 1.0, 2.0)


func _oiseau(p: Vector3, tour: float) -> void:
	var noir := _unie(Color(0.03, 0.035, 0.045), 0.5, 0.1)
	var t := _ici(p, Vector3(0, tour, 0))
	_tour(noir, [Vector2(0.02, -0.26), Vector2(0.06, -0.1), Vector2(0.1, 0.1), Vector2(0.07, 0.28), Vector2(0.035, 0.38), Vector2(0.05, 0.46), Vector2(0, 0.52)], t * Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.24, 0)), 8)
	_tube(_laiton(), t * Vector3(0, 0.67, 0.17), t * Vector3(0, 0.66, 0.33), 0.022, 0.008, 5)


## Bibliothèque ronde : murs clairs, hautes fenêtres, coupole d'ardoise et lanterne de verre.
func _rotonde(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(5.5, -SOUS_SOL), Vector2(5.4, 0.5), Vector2(5.0, 0.6), Vector2(4.75, 0.6)], Transform3D(), 28)
	_tour(_pierre_claire(), [Vector2(4.7, 0.5), Vector2(4.6, 5.6), Vector2(5.0, 5.9), Vector2(5.0, 6.3), Vector2(4.4, 6.3)], Transform3D(), 28)
	_solide_rond(5.0, SOUS_SOL + 7.0, Vector3.DOWN * SOUS_SOL)
	for k in 8:
		var a := TAU * k / 8.0
		if k > 0:
			_fenetre(Vector3(sin(a) * 4.68, 3.0, cos(a) * 4.68), a, 1.1, 2.9)
		var b := a + PI / 8.0
		_tour(_pierre_claire(), [Vector2(0.34, 0.6), Vector2(0.34, 0.9), Vector2(0.24, 1.0), Vector2(0.21, 5.1), Vector2(0.36, 5.4), Vector2(0.36, 5.7)], _ici(Vector3(sin(b) * 5.0, 0, cos(b) * 5.0)), 12)
	_toit_rond(true, [Vector2(5.1, 6.25), Vector2(4.6, 7.5), Vector2(3.5, 8.7), Vector2(2.1, 9.5), Vector2(1.1, 9.8)], Vector3.ZERO, 28)
	_tour(_vitre(), [Vector2(0.9, 9.7), Vector2(0.9, 11.0)], Transform3D(), 12)
	for k in 8:
		var a := TAU * k / 8.0
		_poutre(_laiton(), Vector3(sin(a) * 0.95, 9.7, cos(a) * 0.95), Vector3(sin(a) * 0.95, 11.05, cos(a) * 0.95), 0.1, 0.1)
	_toit_rond(true, [Vector2(1.25, 11.0), Vector2(0.8, 11.7), Vector2(0.0, 12.5)], Vector3.ZERO, 12)
	_tour(_laiton(), [Vector2(0.06, 12.3), Vector2(0.2, 12.6), Vector2(0.05, 12.9), Vector2(0, 13.6)], Transform3D(), 8)
	_porte(Vector3(0, 0.55, 4.82), 0.0, 1.8, 3.0)
	_marches(3.0, 5.7, 3)


# --- Les Meules, Combe-aux-Ruches, le Mont Veilleur ------------------------------------------------

## Grenier de bois sur ses pilotis coiffés de pierres plates.
func _grenier(_r: Dictionary) -> void:
	var bois := _charpente(Color(0.58, 0.44, 0.3))
	for x in [-2.4, 0.0, 2.4]:
		for z in [-2.9, 0.0, 2.9]:
			_bloc(_pierre(), Vector3(0.6, 2.4, 0.6), Vector3(x, -2.0, z))
			_poutre(_sombre(), Vector3(x, 0.3, z), Vector3(x, 1.3, z), 0.3, 0.3)
			_tour(_pierre_claire(), [Vector2(0, 1.28), Vector2(0.55, 1.3), Vector2(0.5, 1.42), Vector2(0, 1.44)], _ici(Vector3(x, 0, z)), 12)
	_boite(_sombre(), Vector3(5.7, 0.28, 6.7), _ici(Vector3(0, 1.58, 0)))
	for k in 12:
		var y := 1.84 + 0.25 * k
		for s in [-1.0, 1.0]:
			_boite(bois, Vector3(0.16, 0.235, 6.3), _ici(Vector3(s * 2.55, y, 0), Vector3(0, 0, s * 0.05)))
			_boite(bois, Vector3(5.2, 0.235, 0.16), _ici(Vector3(0, y, s * 3.1)))
	_solide(Vector3(5.4, 3.4, 6.5), _ici(Vector3(0, 3.1, 0)))
	for s in [-1.0, 1.0]:
		_pignon(bois, 5.2, 2.5, 4.7, s * 3.12, s)
		for z in [-3.1, 0.0, 3.1]:
			_poutre(_sombre(), Vector3(s * 2.68, 1.7, z), Vector3(s * 2.68, 4.9, z), 0.16, 0.18)
	_toit(false, 6.9, 7.9, 3.3, _ici(Vector3(0, 4.15, 0)))
	_boite(_sombre(), Vector3(1.2, 2.0, 0.14), _ici(Vector3(0, 2.75, 3.2)))
	for s in [-0.32, 0.32]:
		_poutre(bois, Vector3(s, 0, 4.9), Vector3(s, 1.75, 3.5), 0.1, 0.1)
	for k in 6:
		_poutre(bois, Vector3(-0.34, 0.15 + 0.28 * k, 4.78 - 0.225 * k), Vector3(0.34, 0.15 + 0.28 * k, 4.78 - 0.225 * k), 0.16, 0.05)
	_objet("wicker_basket_01", Vector3(1.6, 0, 4.2), 0.4, 1.3)
	_objet("wicker_basket_02", Vector3(2.3, 0, 4.0), 1.4, 1.3)


## Neuf pommiers en lignes, échelles et paniers, clôture basse.
func _verger(_r: Dictionary) -> void:
	var rouge := _unie(Color(0.5, 0.05, 0.03), 0.42, 0.0)
	var h := RandomNumberGenerator.new()
	h.seed = 8
	for x in 3:
		for z in 3:
			var p := Vector3(-4.6 + 4.6 * x, 0, -4.6 + 4.6 * z)
			_feuillu("jeune", p, h.randf_range(0.78, 0.95), h.randf() * TAU)
			for k in 16:
				var a := h.randf() * TAU
				var y := h.randf_range(2.0, 3.8)
				var d := h.randf_range(0.9, 1.5)
				_tour(rouge, [Vector2(0, -0.075), Vector2(0.06, -0.05), Vector2(0.082, 0.01), Vector2(0.05, 0.065), Vector2(0, 0.05)], _ici(p + Vector3(sin(a) * d, y, cos(a) * d)), 7)
			for k in 5:
				var a := h.randf() * TAU
				_tour(rouge, [Vector2(0, 0), Vector2(0.075, 0.06), Vector2(0, 0.13)], _ici(p + Vector3(sin(a) * 1.3, 0, cos(a) * 1.3)), 6)
	_objet("wicker_basket_01", Vector3(1.4, 0, 2.0), 0.3, 1.5)
	_objet("wicker_basket_02", Vector3(-3.0, 0, 1.6), 0.9, 1.5)
	var bois := _vieux()
	for s in [0.0, 0.45]:
		_poutre(bois, Vector3(-4.0 + s, 0, 1.3), Vector3(-4.3 + s, 3.2, 0.4), 0.07, 0.07)
	for k in 8:
		_poutre(bois, Vector3(-4.04 - 0.035 * k, 0.3 + 0.36 * k, 1.22 - 0.1 * k), Vector3(-3.56 - 0.035 * k, 0.3 + 0.36 * k, 1.22 - 0.1 * k), 0.05, 0.05)
	_cloture({"points": [Vector3(-7, 0, 7), Vector3(-7, 0, 2.3), Vector3(-7, 0, -2.3), Vector3(-7, 0, -7), Vector3(-2.3, 0, -7), Vector3(2.3, 0, -7), Vector3(7, 0, -7), Vector3(7, 0, -2.3), Vector3(7, 0, 2.3), Vector3(7, 0, 7)]})


## Grande roue à godets qui tourne dans son bassin et remplit une rigole de bois.
func _noria(_r: Dictionary) -> void:
	_bloc(_pierre(), Vector3(7.4, SOUS_SOL + 0.25, 3.4), Vector3(0, -SOUS_SOL, 0))
	for s in [-1.0, 1.0]:
		_bloc(_pierre_claire(), Vector3(7.4, 0.55, 0.4), Vector3(0, 0.2, s * 1.6))
		_bloc(_pierre_claire(), Vector3(0.4, 0.55, 3.4), Vector3(s * 3.6, 0.2, 0))
		for x in [-1.0, 1.0]:
			_poutre(_vieux(), Vector3(x * 1.7, 0.2, s * 1.25), Vector3(0, 3.5, s * 0.95), 0.24, 0.24)
	_quad(_unie(Color(0.05, 0.14, 0.15), 0.04, 0.1), [Vector3(-3.5, 0.55, -1.5), Vector3(3.5, 0.55, -1.5), Vector3(3.5, 0.55, 1.5), Vector3(-3.5, 0.55, 1.5)], Vector3.UP)
	_solide(Vector3(3.0, 6.0, 1.9), _ici(Vector3(0, 3.2, 0)))
	# Rigole sur tréteaux.
	var bois := _charpente(Color(0.55, 0.43, 0.31))
	_poutre(bois, Vector3(-0.6, 6.05, 1.5), Vector3(-7.4, 5.2, 1.5), 0.7, 0.08)
	for s in [-1.0, 1.0]:
		_poutre(bois, Vector3(-0.6, 6.2, 1.5 + s * 0.34), Vector3(-7.4, 5.35, 1.5 + s * 0.34), 0.07, 0.36)
	for x in [-3.0, -6.6]:
		for s in [-1.0, 1.0]:
			_poutre(bois, Vector3(x, -0.8, 1.5 + s * 0.9), Vector3(x, 5.9 + (x + 0.6) * 0.125, 1.5 + s * 0.2), 0.16, 0.16)
	var b = load("res://scripts/ouvrages_regne.gd").new()
	b._roue()
	var roue := MeshInstance3D.new()
	roue.name = "Roue"
	roue.mesh = b._fondre()
	b.racine.free()
	b._corps.free()
	roue.position = Vector3(0, 3.5, 0)
	roue.set_script(preload("res://scripts/tourne.gd"))
	racine.add_child(roue)


func _roue() -> void:
	var bois := _vieux()
	_tube(_fer_noir(), Vector3(0, 0, -1.1), Vector3(0, 0, 1.1), 0.12, 0.12, 8)
	for s in [-0.45, 0.45]:
		for k in 16:
			var a := TAU * k / 16.0
			var b := TAU * (k + 1) / 16.0
			var p := Vector3(cos(a) * 2.9, sin(a) * 2.9, s)
			_poutre(bois, p, Vector3(cos(b) * 2.9, sin(b) * 2.9, s), 0.14, 0.2)
			if k % 2 == 0:
				_poutre(bois, Vector3(0, 0, s), p, 0.12, 0.12)
	for k in 16:
		var a := TAU * k / 16.0
		_boite(_charpente(Color(0.62, 0.48, 0.34)), Vector3(0.5, 0.34, 0.9), Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * 2.95, sin(a) * 2.95, 0)))


## Serre de verre et de fer : voûte ronde, tables de semis.
func _serre(_r: Dictionary) -> void:
	_socle(7.4, 11.0, 0.3)
	var fer := _unie(Color(0.16, 0.26, 0.22), 0.5, 0.5)
	for s in [-1.0, 1.0]:
		_bloc(_pierre_claire(), Vector3(0.35, 0.7, 10.4), Vector3(s * 3.35, 0.3, 0))
	var arc := func(k: int) -> Vector3:
		var a := PI * k / 10.0
		return Vector3(-cos(a) * 3.35, 1.9 + sin(a) * 2.7, 0)
	for j in 9:
		var z := -5.2 + 1.3 * j
		for s in [-1.0, 1.0]:
			_poutre(fer, Vector3(s * 3.35, 0.9, z), Vector3(s * 3.35, 1.9, z), 0.09, 0.09)
			if j < 8:
				_quad(_verre(), [Vector3(s * 3.35, 1.0, z), Vector3(s * 3.35, 1.0, z + 1.3), Vector3(s * 3.35, 1.9, z + 1.3), Vector3(s * 3.35, 1.9, z)], Vector3(s, 0, 0))
		for k in 10:
			var a: Vector3 = arc.call(k) + Vector3(0, 0, z)
			var b: Vector3 = arc.call(k + 1) + Vector3(0, 0, z)
			_poutre(fer, a, b, 0.08, 0.09)
			if j < 8:
				_quad(_verre(), [a, a + Vector3(0, 0, 1.3), b + Vector3(0, 0, 1.3), b], a + b - Vector3(0, 3.6, 2.0 * z))
				_poutre(fer, a, a + Vector3(0, 0, 1.3), 0.045, 0.045)
	for s in [-1.0, 1.0]:
		for k in 9:
			var a: Vector3 = arc.call(k + 1)
			_poutre(fer, Vector3(a.x, 0.3, s * 5.2), Vector3(a.x, a.y, s * 5.2), 0.06, 0.06)
		for k in 10:
			var a: Vector3 = arc.call(k)
			var b: Vector3 = arc.call(k + 1)
			_quad(_verre(), [Vector3(a.x, 0.4, s * 5.2), Vector3(b.x, 0.4, s * 5.2), Vector3(b.x, b.y, s * 5.2), Vector3(a.x, a.y, s * 5.2)], Vector3(0, 0, s))
	_solide(Vector3(7.0, 4.6, 10.6), _ici(Vector3(0, 2.4, 0)))
	var h := RandomNumberGenerator.new()
	h.seed = 5
	for s in [-1.0, 1.0]:
		_boite(_vieux(), Vector3(1.5, 0.1, 9.0), _ici(Vector3(s * 2.1, 1.1, 0)))
		for j in 4:
			_poutre(_vieux(), Vector3(s * 2.1, 0.3, -4.0 + 2.6 * j), Vector3(s * 2.1, 1.1, -4.0 + 2.6 * j), 0.9, 0.1)
		for k in 22:
			var p := Vector3(s * 2.1 + h.randf_range(-0.55, 0.55), 1.14, -4.3 + 0.4 * k)
			_tour(_unie(Color(0.5, 0.22, 0.12), 0.9, 0.0), [Vector2(0.1, 0), Vector2(0.15, 0.2), Vector2(0.16, 0.24), Vector2(0, 0.2)], _ici(p), 8)
			_plante(["fern_02", "shrub_sorrel_01", "nettle_plant", "periwinkle_plant"][k % 4], p + Vector3.UP * 0.18, [0.55, 1.0, 1.0, 1.4][k % 4], k)


## Kiosque à musique : huit colonnes de bois peint, toit d'ardoise en cloche.
func _kiosque(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(3.6, -SOUS_SOL), Vector2(3.5, 0.6), Vector2(0, 0.6)], Transform3D(), 8)
	_solide_rond(3.5, SOUS_SOL + 0.6, Vector3.DOWN * SOUS_SOL)
	_tour(_charpente(Color(0.7, 0.53, 0.36)), [Vector2(3.6, 0.58), Vector2(3.6, 0.72), Vector2(0, 0.72)], Transform3D(), 8)
	var blanc := _charpente(Color(0.92, 0.88, 0.78))
	for k in 8:
		var a := TAU * k / 8.0
		var b := TAU * (k + 1) / 8.0
		var p := Vector3(cos(a) * 3.2, 0, sin(a) * 3.2)
		var q := Vector3(cos(b) * 3.2, 0, sin(b) * 3.2)
		_tour(blanc, [Vector2(0.2, 0.7), Vector2(0.2, 0.95), Vector2(0.11, 1.05), Vector2(0.1, 3.5), Vector2(0.22, 3.8), Vector2(0.22, 3.95)], _ici(p), 10)
		_solide_rond(0.15, 3.2, p + Vector3.UP * 0.7)
		_poutre(blanc, p + Vector3.UP * 4.0, q + Vector3.UP * 4.0, 0.2, 0.26)
		if k != 1:
			_poutre(blanc, p + Vector3.UP * 1.65, q + Vector3.UP * 1.65, 0.1, 0.08)
			for j in 6:
				var c := p.lerp(q, (j + 0.5) / 6.0)
				_poutre(blanc, c + Vector3.UP * 0.72, c + Vector3.UP * 1.65, 0.05, 0.05)
		for j in 7:
			var t := (j + 0.5) / 7.0
			_poutre(_laiton(), p.lerp(q, t) + Vector3.UP * 3.88, p.lerp(q, t) + Vector3.UP * (3.88 - 0.55 * absf(2.0 * t - 1.0) - 0.06), 0.06, 0.04)
	_toit_rond(true, [Vector2(4.0, 3.95), Vector2(3.0, 4.7), Vector2(1.9, 5.2), Vector2(1.1, 6.0), Vector2(0.5, 6.9), Vector2(0.0, 7.5)], Vector3.ZERO, 8)
	_tour(_laiton(), [Vector2(0.06, 7.3), Vector2(0.2, 7.6), Vector2(0.05, 7.9), Vector2(0, 8.6)], Transform3D(), 8)
	_marches(1.8, 3.6, 3)
	_objet("wooden_stool_01", Vector3(-0.9, 0.72, -0.4), 0.3, 1.0)
	_objet("wooden_stool_01", Vector3(0.8, 0.72, -0.8), 1.3, 1.0)


## Front de taille en gradins, blocs débités, chevalet de levage.
func _carriere(_r: Dictionary) -> void:
	var bleue := _mur("UnevenBrick", 5.5, Color(0.62, 0.74, 0.86))
	var h := RandomNumberGenerator.new()
	h.seed = 21
	for k in 3:
		for j in 6 - k:
			var l := 2.1 + h.randf_range(-0.2, 0.4)
			_bloc(bleue, Vector3(l, SOUS_SOL + 1.5 + 1.5 * k, 2.2), Vector3(-5.4 + 2.1 * j + 1.0 * k, -SOUS_SOL, -2.0 - 1.7 * k + h.randf_range(-0.25, 0.25)), h.randf_range(-0.05, 0.05))
	for k in 9:
		_bloc(bleue, Vector3(1.1, 0.7, 0.8), Vector3(-4.4 + 1.3 * (k % 4) + 0.5 * int(k / 4.0), 0.7 * int(k / 4.0), 3.2), h.randf_range(-0.08, 0.08))
	var bois := _vieux()
	for s in [-1.0, 1.0]:
		_poutre(bois, Vector3(3.0 + s * 1.6, -0.4, 1.6), Vector3(3.0, 5.6, 1.0), 0.22, 0.22)
	_poutre(bois, Vector3(3.0, -0.4, -1.4), Vector3(3.0, 5.6, 1.0), 0.2, 0.2)
	_cordage(Vector3(3.0, 5.5, 1.0), Vector3(3.0, 1.9, 1.0), 0.03)
	_boite(bleue, Vector3(1.3, 0.8, 0.9), _ici(Vector3(3.0, 1.45, 1.0), Vector3(0, 0.5, 0)))
	_tube(bois, Vector3(2.0, 1.1, 1.75), Vector3(4.0, 1.1, 1.75), 0.16, 0.16, 10)
	_objet("sledgehammer_01", Vector3(-1.0, 0.75, 3.2), 0.4, 1.0)
	_objet("wooden_bucket_01", Vector3(0.9, 0, 3.6), 0.4, 1.0)


## Observatoire : tour ronde, coupole de cuivre fendue, grande lunette qui regarde le ciel.
func _observatoire(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(4.5, -SOUS_SOL), Vector2(4.3, 0.8), Vector2(3.9, 1.0), Vector2(3.7, 6.6), Vector2(4.2, 7.0), Vector2(4.2, 7.4), Vector2(3.5, 7.4)], Transform3D(), 24)
	_solide_rond(4.2, SOUS_SOL + 8.0, Vector3.DOWN * SOUS_SOL)
	for k in 24:
		var a := TAU * k / 24.0
		_boite(_pierre_claire(), Vector3(0.7, 0.3, 0.3), _ici(Vector3(sin(a) * 3.84, 3.9, cos(a) * 3.84), Vector3(0, a, 0)))
	for k in [1, 2, 4, 5]:
		var a: float = TAU * k / 6.0
		_fenetre(Vector3(sin(a) * 3.84, 4.9 if k % 2 == 0 else 2.6, cos(a) * 3.84), a, 0.8, 1.6)
	var cuivre := _unie(Color(0.2, 0.42, 0.36), 0.55, 0.45)
	# Coupole en fuseaux, avec une fente ouverte vers +Z.
	for k in 24:
		if k == 0 or k == 23:
			continue
		var a := TAU * k / 24.0
		var b := TAU * (k + 1) / 24.0
		for j in 7:
			var u := PI * 0.5 * j / 7.0
			var v := PI * 0.5 * (j + 1) / 7.0
			var pt := func(x: float, y: float) -> Vector3: return Vector3(sin(x) * cos(y), sin(y), cos(x) * cos(y)) * 3.6 + Vector3.UP * 7.4
			_quad(cuivre, [pt.call(a, u), pt.call(b, u), pt.call(b, v), pt.call(a, v)], (pt.call((a + b) * 0.5, (u + v) * 0.5) as Vector3) - Vector3.UP * 7.4)
		var avant := Vector3(sin(a) * 3.64, 7.4, cos(a) * 3.64)
		for j in 7:
			var v := PI * 0.5 * (j + 1) / 7.0
			var p := Vector3(sin(a) * cos(v), sin(v), cos(a) * cos(v)) * 3.64 + Vector3.UP * 7.4
			_poutre(_laiton(), avant, p, 0.07, 0.07)
			avant = p
	var sens := Vector3(0, 0.62, 0.78)
	var c := Vector3(0, 8.3, 0.2)
	_tube(_laiton(), c - sens * 1.2, c + sens * 2.4, 0.32, 0.4, 16)
	_tube(_sombre(), c + sens * 2.4, c + sens * 4.4, 0.46, 0.52, 16)
	_tube(_laiton(), c + sens * 4.3, c + sens * 4.5, 0.58, 0.58, 16)
	_tube(_unie(Color(0.1, 0.2, 0.3), 0.03, 0.2), c + sens * 4.5, c + sens * 4.52, 0.5, 0.5, 16)
	_porte(Vector3(0, 0.6, 4.1), 0.0, 1.4, 2.5)
	_marches(2.2, 4.6, 3)


## Sémaphore : haut mât à deux bras de signal, sur sa plate-forme.
func _semaphore(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(2.6, -SOUS_SOL), Vector2(2.4, 2.4), Vector2(2.7, 2.6), Vector2(2.7, 2.9), Vector2(0, 2.9)], Transform3D(), 16)
	_solide_rond(2.5, SOUS_SOL + 2.9, Vector3.DOWN * SOUS_SOL)
	var bois := _vieux()
	_tube(bois, Vector3(0, 2.8, 0), Vector3(0, 12.0, 0), 0.24, 0.15, 10)
	for a in [0.0, PI * 0.5, PI, PI * 1.5]:
		var o := Vector3(sin(a), 0, cos(a))
		_cordage(o * 2.5 + Vector3.UP * 2.95, Vector3(0, 9.5, 0), 0.025)
		_poutre(bois, o * 1.3 + Vector3.UP * 2.9, Vector3(0, 5.0, 0), 0.14, 0.14)
	_poutre(bois, Vector3(-2.3, 10.6, 0.2), Vector3(2.3, 11.6, 0.2), 0.2, 0.3)
	var rouge := _charpente(Color(0.62, 0.14, 0.1))
	var blanc := _charpente(Color(0.92, 0.88, 0.78))
	for b in [[Vector3(-2.3, 10.6, 0.3), Vector3(-3.4, 12.4, 0.3)], [Vector3(2.3, 11.6, 0.3), Vector3(3.3, 9.8, 0.3)]]:
		for k in 3:
			_poutre(rouge if k != 1 else blanc, b[0].lerp(b[1], k / 3.0), b[0].lerp(b[1], (k + 1) / 3.0), 0.08, 0.5)
	for k in 9:
		_poutre(bois, Vector3(-0.3, 3.3 + 0.8 * k, 0.24), Vector3(0.3, 3.3 + 0.8 * k, 0.24), 0.06, 0.06)
	_porte(Vector3(0, 0, 2.5), 0.0, 1.1, 2.0)


## Cercle de pierres levées, une lanterne au milieu.
func _cercle(_r: Dictionary) -> void:
	var h := RandomNumberGenerator.new()
	h.seed = 17
	for k in 12:
		var a := TAU * k / 12.0
		var haut := h.randf_range(1.5, 2.7)
		var t := _ici(Vector3(sin(a) * 4.6, haut * 0.5 - 0.5, cos(a) * 4.6), Vector3(h.randf_range(-0.05, 0.05), a + h.randf_range(-0.1, 0.1), h.randf_range(-0.05, 0.05)))
		_boite(_pierre(), Vector3(0.8, haut + 1.0, 0.34), t)
		_boite(_laiton(), Vector3(0.34, 0.2, 0.03), t * _ici(Vector3(0, haut * 0.16 + 0.3, -0.18)))
		_solide(Vector3(0.9, haut + 1.0, 0.5), t)
		_plante(["flower_empodium", "celandine_01", "periwinkle_plant"][k % 3], Vector3(sin(a) * 4.1, 0, cos(a) * 4.1), 2.2, k)
	_tour(_pierre_claire(), [Vector2(1.3, -1.5), Vector2(1.3, 0.2), Vector2(0.8, 0.25), Vector2(0.5, 1.0), Vector2(0.7, 1.15), Vector2(0, 1.2)], Transform3D(), 16)
	_solide_rond(0.9, 1.2, Vector3.ZERO)
	_objet("wooden_lantern_01", Vector3(0, 1.18, 0), 0.3, 1.6)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 1.7, 0)
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 0.9
	l.omni_range = 7.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 50.0
	racine.add_child(l)
