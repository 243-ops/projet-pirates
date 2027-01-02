extends "res://scripts/batisses_valcendre.gd"
## Ce que l'on fait bâtir à Valcendre (scripts/regnes/valcendre.gd) : ancrerie, marteau à eau, grand soufflet, orgue à vapeur, chai, étang aux
## carpes, pavillon des sels, mur coupe-feu. Façade vers +Z, collisions comprises ; choisi tout seul par ouvrages_regne.gd `elever()`.

func _cuivre() -> Material:
	return _precieux(0.42, 0.7)


func _eau_sombre() -> Material:
	return _unie(Color(0.04, 0.13, 0.13), 0.04, 0.1)


## Une ancre : verge debout, organeau en haut, deux bras courbes et leurs pattes.
func _ancre(t: Transform3D, h: float) -> void:
	var m := _fer_noir()
	_poutre(m, t * Vector3(0, 0, 0), t * Vector3(0, h, 0), h * 0.085, h * 0.085)
	_poutre(_vieux(), t * Vector3(0, h * 0.86, -h * 0.34), t * Vector3(0, h * 0.86, h * 0.34), h * 0.1, h * 0.1)
	for k in 10:
		var a := TAU * k / 10.0
		var b := TAU * (k + 1) / 10.0
		_tube(m, t * Vector3(cos(a) * h * 0.09, h * 1.07 + sin(a) * h * 0.09, 0), t * Vector3(cos(b) * h * 0.09, h * 1.07 + sin(b) * h * 0.09, 0), h * 0.022, h * 0.022, 6)
	for s in [-1.0, 1.0]:
		for k in 5:
			var a := PI * 0.5 * k / 5.0
			var b := PI * 0.5 * (k + 1) / 5.0
			_poutre(m, t * Vector3(s * sin(a) * h * 0.42, h * 0.34 - cos(a) * h * 0.34, 0), t * Vector3(s * sin(b) * h * 0.42, h * 0.34 - cos(b) * h * 0.34, 0), h * (0.09 - 0.008 * k), h * (0.09 - 0.008 * k))
		_boite(m, Vector3(h * 0.05, h * 0.24, h * 0.2), t * Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3(s * h * 0.38, h * 0.3, 0)))


func _ancrerie(_r: Dictionary) -> void:
	var bois := _sombre()
	_bloc(_pierre(), Vector3(11.0, SOUS_SOL + 0.3, 7.0), Vector3(0, -SOUS_SOL, 0))
	# Le portique, et l'ancre du jour, encore rouge aux pattes.
	for x in [-4.6, 4.6]:
		for z in [-1.0, 1.0]:
			_poutre(bois, Vector3(x, 0.2, z * 2.3), Vector3(x, 6.4, z * 0.2), 0.3, 0.3)
		_poutre(bois, Vector3(x, 2.3, -1.7), Vector3(x, 2.3, 1.7), 0.2, 0.2)
		_solide(Vector3(0.6, 5.0, 4.0), _ici(Vector3(x, 2.6, 0)))
	_poutre(bois, Vector3(-5.4, 6.5, 0), Vector3(5.4, 6.5, 0), 0.4, 0.44)
	_ancre(_ici(Vector3(0.6, 0.75, 0)), 4.2)
	_cordage(Vector3(0.6, 5.5, 0), Vector3(0.6, 6.3, 0), 0.06)
	for s in [-1.0, 1.0]:
		_boite(_braise(), Vector3(0.3, 0.42, 0.66), Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3(0.6 + s * 1.6, 2.35, 0)))
	_poser_lueur(Vector3(0.6, 1.9, 0.9), 1.6, 7.0)
	# La fosse de coulée, et les ancres finies contre le mur.
	_boite(_pierre_claire(), Vector3(3.4, 0.3, 1.6), _ici(Vector3(0.6, 0.35, 0)))
	_boite(_braise(), Vector3(2.8, 0.06, 1.0), _ici(Vector3(0.6, 0.5, 0)))
	_bloc(_pierre(), Vector3(11.0, 2.2, 0.6), Vector3(0, 0.2, -3.2))
	for k in 3:
		_ancre(Transform3D(Basis(Vector3.RIGHT, -0.3) * Basis(Vector3.UP, 0.1 * k), Vector3(-3.6 + 2.5 * k, 0.35, -2.0)), 2.2)
	_cheminee(Vector3(4.1, 0.2, -2.9), 0.8, 9.0)


## Le marteau à eau : une roue, un arbre à cames, et une tête de fonte grosse comme un veau.
func _martinet(_r: Dictionary) -> void:
	var bois := _vieux()
	_bloc(_pierre(), Vector3(10.4, SOUS_SOL + 0.3, 7.6), Vector3(0, -SOUS_SOL, 0))
	for s in [-1.0, 1.0]:
		_bloc(_pierre_claire(), Vector3(0.35, 0.6, 6.6), Vector3(-3.7 + s * 0.95, 0.2, 0))
	_quad(_eau_sombre(), [Vector3(-4.5, 0.5, -3.3), Vector3(-2.9, 0.5, -3.3), Vector3(-2.9, 0.5, 3.3), Vector3(-4.5, 0.5, 3.3)], Vector3.UP)
	# La roue, dans le plan (y, z).
	var c := Vector3(-3.7, 2.9, 0)
	for x in [-0.45, 0.45]:
		for k in 16:
			var a := TAU * k / 16.0
			var b := TAU * (k + 1) / 16.0
			_poutre(bois, c + Vector3(x, cos(a) * 2.6, sin(a) * 2.6), c + Vector3(x, cos(b) * 2.6, sin(b) * 2.6), 0.14, 0.2)
			if k % 2 == 0:
				_poutre(bois, c + Vector3(x, 0, 0), c + Vector3(x, cos(a) * 2.6, sin(a) * 2.6), 0.12, 0.12)
	for k in 16:
		var a := TAU * k / 16.0
		_boite(_sombre(), Vector3(0.9, 0.34, 0.08), Transform3D(Basis(Vector3.RIGHT, a), c + Vector3(0, cos(a) * 2.62, sin(a) * 2.62)))
	_solide(Vector3(1.6, 5.6, 5.4), _ici(c))
	_tube(_sombre(), c - Vector3(0.9, 0, 0), Vector3(1.0, 2.9, 0), 0.28, 0.28, 10)
	for x in [-2.4, 0.9]:
		_poutre(_sombre(), Vector3(x, 0.2, -1.1), Vector3(x, 3.0, 0), 0.3, 0.3)
		_poutre(_sombre(), Vector3(x, 0.2, 1.1), Vector3(x, 3.0, 0), 0.3, 0.3)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		_poutre(_fer_noir(), Vector3(0.2, 2.9, 0), Vector3(0.2, 2.9 + cos(a) * 0.72, sin(a) * 0.72), 0.16, 0.16)
	# Le marteau, levé, au-dessus d'un lingot rouge.
	_poutre(_sombre(), Vector3(0.2, 2.35, -2.5), Vector3(0.2, 3.0, 2.3), 0.3, 0.34)
	_boite(_fer_noir(), Vector3(0.8, 1.1, 0.8), _ici(Vector3(0.2, 2.75, 2.3), Vector3(-0.13, 0, 0)))
	_bloc(_sombre(), Vector3(1.3, 0.7, 1.3), Vector3(0.2, 0.2, 2.3))
	_bloc(_fer_noir(), Vector3(0.9, 0.5, 0.9), Vector3(0.2, 0.9, 2.3))
	_boite(_braise(), Vector3(0.9, 0.16, 0.34), _ici(Vector3(0.35, 1.48, 2.3)))
	_poser_lueur(Vector3(0.4, 1.9, 2.8), 1.4, 6.0)
	# Le toit du forgeron, à côté.
	for x in [2.1, 4.8]:
		for z in [-2.8, 2.8]:
			_bloc(bois, Vector3(0.26, 3.1, 0.26), Vector3(x, 0.2, z))
	_toit(true, 4.4, 7.2, 1.5, _ici(Vector3(3.45, 3.4, 0)))
	_objet("sledgehammer_01", Vector3(3.0, 0.32, 1.9), 0.4)
	_objet("wooden_barrels_01", Vector3(3.6, 0.3, -1.8), 1.2)


## Le grand soufflet : deux poumons de cuir qui respirent pour tout le quartier.
func _grand_soufflet(_r: Dictionary) -> void:
	var cuir := _unie(Color(0.3, 0.13, 0.06), 0.62, 0.0)
	_bloc(_pierre(), Vector3(8.6, SOUS_SOL + 0.35, 6.4), Vector3(0, -SOUS_SOL, 0))
	for s in [-1.0, 1.0]:
		var x: float = s * 1.75
		var ouvre := 1.5 if s < 0 else 0.8
		for k in 7:
			var u := k / 6.0
			var y := 1.1 + ouvre * u
			var l := 2.9 - 0.2 * (k % 2)
			_boite(cuir if k % 6 else _sombre(), Vector3(l, ouvre / 6.0 + 0.05 if k % 6 else 0.2, 3.9 - 0.15 * (k % 2)), _ici(Vector3(x, y, -0.3), Vector3(-0.05 * ouvre * u, 0, 0)))
		for z in [-1.9, 1.4]:
			_bloc(_sombre(), Vector3(3.0, 0.8, 0.3), Vector3(x, 0.25, z))
		_poutre(_sombre(), Vector3(x, 1.2 + ouvre, 1.0), Vector3(x, 4.6, 0.3), 0.14, 0.14)
		_tube(_cuivre(), Vector3(x, 1.2, 1.8), Vector3(x * 0.25, 1.0, 3.3), 0.3, 0.16, 12)
	_solide(Vector3(7.0, 3.0, 4.4), _ici(Vector3(0, 1.7, -0.2)))
	# Le balancier.
	for z in [-2.9, 2.6]:
		for s in [-1.0, 1.0]:
			_poutre(_vieux(), Vector3(s * 3.6, 0.2, z), Vector3(s * 0.3, 5.0, z), 0.26, 0.26)
	_poutre(_vieux(), Vector3(0, 5.0, -3.2), Vector3(0, 5.0, 2.9), 0.3, 0.3)
	_poutre(_sombre(), Vector3(-2.6, 4.9, 0.3), Vector3(2.6, 4.2, 0.3), 0.26, 0.3)
	_boite(_cuivre(), Vector3(0.9, 0.3, 0.5), _ici(Vector3(0, 5.3, 2.8)))
	_boite(_cuivre(), Vector3(0.2, 0.8, 0.2), _ici(Vector3(0, 5.0, 2.95)))


## L'orgue à vapeur : des tuyaux de cuivre en demi-cercle, accordés sur le volcan.
func _orgue_vapeur(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(5.2, -SOUS_SOL), Vector2(5.2, 0.2), Vector2(5.0, 0.3), Vector2(0, 0.3)], Transform3D(), 32)
	_tour(_pierre_claire(), [Vector2(4.1, 0.28), Vector2(4.1, 0.55), Vector2(0, 0.56)], Transform3D(), 32)
	_solide_rond(4.1, 0.55, Vector3.ZERO)
	for k in 15:
		var a := PI + PI * (k + 0.5) / 15.0
		var p := Vector3(cos(a) * 3.2, 0.5, sin(a) * 3.2)
		var h := 2.4 + 5.2 * pow(sin(PI * (k + 0.5) / 15.0), 1.4) * (1.0 if k % 2 == 0 else 0.84)
		var r := 0.17 + 0.03 * h * 0.5
		_tour(_cuivre(), [Vector2(r * 0.4, 0), Vector2(r, 0.55), Vector2(r, 0.62), Vector2(r * 1.08, 0.64), Vector2(r, 0.7), Vector2(r, h), Vector2(r * 1.2, h + 0.1), Vector2(r * 0.8, h + 0.1), Vector2(r * 0.7, h - 0.4)], _ici(p), 14)
		_boite(_fer_noir(), Vector3(r * 1.1, 0.16, 0.06), _ici(p + Vector3(-cos(a), 0, -sin(a)) * r + Vector3.UP * 1.05, Vector3(0, -a - PI * 0.5, 0)))
		if k % 4 == 1:
			_fumer(p + Vector3.UP * (h + 0.2), 0.7, 7.0, Color(0.95, 0.96, 0.97, 0.2), 8)
	_solide(Vector3(6.6, 5.0, 1.0), _ici(Vector3(0, 2.5, -2.6)))
	for y in [1.9, 3.1]:
		for k in 14:
			var a := PI + PI * (k + 0.5) / 15.0
			var b := PI + PI * (k + 1.5) / 15.0
			_poutre(_laiton(), Vector3(cos(a) * 2.9, y, sin(a) * 2.9), Vector3(cos(b) * 2.9, y, sin(b) * 2.9), 0.1, 0.12)
	# Le clavier et son tabouret.
	_bloc(_sombre(), Vector3(2.0, 0.85, 0.7), Vector3(0, 0.5, -0.5))
	for k in 18:
		_boite(_unie(Color(0.82, 0.76, 0.62) if k % 3 else Color(0.06, 0.05, 0.05), 0.35, 0.0), Vector3(0.09, 0.05, 0.4), _ici(Vector3(-0.85 + 0.1 * k, 1.38, -0.32)))
	_objet("wooden_stool_01", Vector3(0, 0.56, 0.7), 0.3)


## Le chai : une longue voûte à demi enterrée, une porte ronde, des foudres.
func _chai(_r: Dictionary) -> void:
	var r := 3.6
	var long := 9.0
	for k in 14:
		var a := PI * k / 14.0
		var b := PI * (k + 1) / 14.0
		var pa := Vector3(cos(a) * r, 0.4 + sin(a) * r * 0.92, 0)
		var pb := Vector3(cos(b) * r, 0.4 + sin(b) * r * 0.92, 0)
		var n := (pa + pb).normalized()
		_quad(_pierre(), [pa + Vector3(0, 0, -long * 0.5), pa + Vector3(0, 0, long * 0.5), pb + Vector3(0, 0, long * 0.5), pb + Vector3(0, 0, -long * 0.5)], Vector3(n.x, n.y, 0))
		for s in [-1.0, 1.0]:
			_poutre(_pierre_claire(), pa * 1.03 + Vector3(0, 0, s * long * 0.5), pb * 1.03 + Vector3(0, 0, s * long * 0.5), 0.5, 0.5)
			var bas := Vector3(0, 0.4, s * (long * 0.5 - 0.1))
			_quad(_crepi(Color(0.98, 0.9, 0.76)), [Vector3(pa.x, bas.y, bas.z), pa + Vector3(0, 0, bas.z), pb + Vector3(0, 0, bas.z), Vector3(pb.x, bas.y, bas.z)], Vector3(0, 0, s))
	_bloc(_pierre(), Vector3(r * 2.0 + 0.6, SOUS_SOL + 0.42, long + 0.5), Vector3(0, -SOUS_SOL, 0))
	_solide(Vector3(r * 2.0, 2.6, long), _ici(Vector3(0, 1.6, 0)))
	_solide(Vector3(r * 1.2, 1.6, long), _ici(Vector3(0, 3.0, 0)))
	# La porte ronde, cerclée comme un fond de tonneau.
	var d := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.75, long * 0.5 - 0.1))
	_tour(_sombre(), [Vector2(1.3, 0), Vector2(1.3, 0.14), Vector2(0, 0.16)], d, 24)
	_tour(_fer_noir(), [Vector2(1.28, 0), Vector2(1.42, 0.1), Vector2(1.42, 0.2), Vector2(1.28, 0.22)], d, 24)
	for x in [-0.62, 0.0, 0.62]:
		_boite(_vieux(), Vector3(0.5, 2.3 - absf(x), 0.06), _ici(Vector3(x, 1.75, long * 0.5 + 0.06)))
	_boite(_fer_noir(), Vector3(2.4, 0.1, 0.05), _ici(Vector3(0, 1.75, long * 0.5 + 0.1)))
	_marches(2.6, long * 0.5 + 0.5, 2)
	for k in 3:
		_objet("wine_barrel_01", Vector3(2.0 + 0.9 * (k % 2), 0.0, long * 0.5 + 1.0 + 0.9 * int(k / 2.0)), 0.6 * k)
	_objet("wine_barrel_01", Vector3(-2.4, 0.0, long * 0.5 + 1.1), 0.2, 1.2)
	_enseigne(Vector3(0, 4.9, long * 0.5), Color(0.34, 0.04, 0.12))
	_cheminee(Vector3(0, 3.2, -long * 0.3), 0.32, 2.4, false)


## L'étang aux carpes : une eau calme, des pierres plates, un petit pont bossu.
func _etang(_r: Dictionary) -> void:
	_tour(_pierre_claire(), [Vector2(5.4, -1.6), Vector2(5.4, 0.3), Vector2(5.25, 0.38), Vector2(4.8, 0.36), Vector2(4.75, -0.4)], Transform3D(), 30)
	_tour(_eau_sombre(), [Vector2(4.8, 0.14), Vector2(0, 0.15)], Transform3D(), 30)
	for k in 9:
		var a := k * 2.4
		var p := Vector3(cos(a), 0, sin(a)) * (1.6 + 0.35 * k)
		if absf(p.x) < 1.3:
			continue
		_tour(_unie(Color(0.13, 0.27, 0.09), 0.5, 0.0), [Vector2(0.42, 0.175), Vector2(0, 0.19)], _ici(p), 9)
		if k % 3 == 0:
			for j in 8:
				var b := TAU * j / 8.0
				_tube(_unie(Color(0.86, 0.5, 0.56), 0.5, 0.0), p + Vector3(0, 0.2, 0), p + Vector3(cos(b) * 0.17, 0.36, sin(b) * 0.17), 0.05, 0.008, 5)
	for k in 6:
		var a := k * 1.9 + 0.5
		var p := Vector3(cos(a) * 2.9, 0.15, sin(a) * 2.9)
		_tube(_unie(Color(0.85, 0.24, 0.05) if k % 2 else Color(0.85, 0.8, 0.7), 0.25, 0.0), p, p + Vector3(-sin(a), 0, cos(a)) * 0.5, 0.075, 0.015, 7)
	# Le pont.
	for k in 14:
		var u := (k + 0.5) / 14.0
		var z := lerpf(-5.6, 5.6, u)
		_boite(_vieux(), Vector3(1.9, 0.09, 0.74), _ici(Vector3(0, 0.4 + 1.1 * sin(u * PI), z), Vector3(-1.1 * PI * cos(u * PI) / 11.2, 0, 0)))
		_solide(Vector3(1.9, 0.2, 0.86), _ici(Vector3(0, 0.34 + 1.1 * sin(u * PI), z), Vector3(-1.1 * PI * cos(u * PI) / 11.2, 0, 0)))
		if k % 3 == 0:
			for s in [-1.0, 1.0]:
				_poutre(_sombre(), Vector3(s * 0.9, 0.3 + 1.1 * sin(u * PI), z), Vector3(s * 0.9, 1.3 + 1.1 * sin(u * PI), z), 0.1, 0.1)
				if k < 12:
					var v := (k + 3.5) / 14.0
					_poutre(_sombre(), Vector3(s * 0.9, 1.25 + 1.1 * sin(u * PI), z), Vector3(s * 0.9, 1.25 + 1.1 * sin(v * PI), lerpf(-5.6, 5.6, v)), 0.09, 0.1)
	for s in [-1.0, 1.0]:
		_objet("wooden_lantern_01", Vector3(s * 1.5, 0.38, 5.1), 0.4 * s, 1.3)


## Le pavillon des sels : huit poteaux, un toit en pointe, des cônes blancs et roses qui sèchent.
func _pavillon_des_sels(_r: Dictionary) -> void:
	_tour(_pierre(), [Vector2(4.6, -SOUS_SOL), Vector2(4.6, 0.3), Vector2(4.45, 0.4), Vector2(0, 0.4)], Transform3D(), 8)
	_solide_rond(4.4, 0.4, Vector3.ZERO)
	for k in 8:
		var a := TAU * k / 8.0
		_bloc(_vieux(), Vector3(0.26, 3.1, 0.26), Vector3(cos(a) * 3.9, 0.35, sin(a) * 3.9), -a)
		var b := a + TAU / 8.0
		_poutre(_sombre(), Vector3(cos(a) * 3.9, 3.4, sin(a) * 3.9), Vector3(cos(b) * 3.9, 3.4, sin(b) * 3.9), 0.2, 0.24)
	_toit_rond(false, [Vector2(4.95, 3.3), Vector2(3.0, 4.35), Vector2(1.4, 5.4), Vector2(0.3, 6.6)], Vector3.ZERO, 8)
	_tour(_cuivre(), [Vector2(0.3, 6.5), Vector2(0.34, 6.7), Vector2(0.12, 6.9), Vector2(0.2, 7.1), Vector2(0, 7.7)], Transform3D(), 12)
	for q: Array in [[-1.6, -1.2, 1.3, 0], [0.5, -2.0, 1.0, 1], [2.0, -0.5, 1.2, 0], [-2.4, 0.9, 0.8, 1], [0.2, 0.2, 0.75, 0]]:
		_tour(_unie(Color(0.93, 0.92, 0.88) if q[3] == 0 else Color(0.9, 0.66, 0.6), 0.85, 0.0), [Vector2(q[2] * 0.75, 0), Vector2(q[2] * 0.5, q[2] * 0.55), Vector2(q[2] * 0.14, q[2] * 1.05), Vector2(0, q[2] * 1.1)], _ici(Vector3(q[0], 0.4, q[1])), 14)
	_objet("wicker_basket_01", Vector3(1.8, 0.4, 1.9), 0.5, 1.3)
	_objet("wooden_bucket_01", Vector3(-0.9, 0.4, 2.3), 0.0, 1.0)


## Le mur coupe-feu : un rempart de basalte en coin, qui détourne une coulée.
func _coupe_feu(_r: Dictionary) -> void:
	for s in [-1.0, 1.0]:
		for k in 5:
			var p := Vector3(s * (0.6 + 1.3 * k), 0, 3.2 - 1.15 * k)
			_bloc(_pierre(), Vector3(1.9, SOUS_SOL + 3.9 - 0.22 * k, 1.5), p - Vector3.UP * SOUS_SOL, s * 0.72)
			_bloc(_pierre_claire(), Vector3(2.0, 0.26, 1.7), p + Vector3.UP * (3.9 - 0.22 * k), s * 0.72)
			if k % 2 == 0:
				_bloc(_pierre(), Vector3(0.8, 0.8, 1.4), p + Vector3.UP * (4.1 - 0.22 * k), s * 0.72)
	_oriflamme(Vector3(0, 4.2, 2.6), 4.4, 2.0)
	_boite(_cuivre(), Vector3(1.3, 0.5, 0.4), _ici(Vector3(0, 2.5, 4.1)))
	_boite(_cuivre(), Vector3(0.22, 1.5, 0.22), _ici(Vector3(0, 1.9, 4.1)))


## Jeunes vignes : quatre rangs de ceps liés à leurs échalas, dans une terre noire de cendre, avec les paniers du vendangeur.
func _vignes(_r: Dictionary) -> void:
	var terre := _unie(Color(0.075, 0.062, 0.058), 0.97, 0.0)
	var h := RandomNumberGenerator.new()
	h.seed = 23
	for rang in 4:
		var z := -5.1 + 3.4 * rang
		_tour(terre, [Vector2(1.0, -0.3), Vector2(0.9, 0.02), Vector2(0.45, 0.16), Vector2(0, 0.18)], Transform3D(Basis.from_scale(Vector3(6.9, 1.0, 0.85)), Vector3(0, 0, z)), 20)
		for k in 7:
			var x := -5.7 + 1.9 * k
			if k % 2 == 0:
				_poutre(_vieux(), Vector3(x, -0.3, z), Vector3(x + h.randf_range(-0.05, 0.05), 1.75, z), 0.09, 0.09)
			_feuillu("vigne", Vector3(x + 0.35, 0.12, z), h.randf_range(0.95, 1.25), h.randf() * TAU)
		for y in [0.85, 1.45]:
			_cordage(Vector3(-5.7, y, z), Vector3(5.7, y, z), 0.012, 0.05)
	_objet("wicker_basket_01", Vector3(2.6, 0, 1.7), 0.3, 1.6)
	_objet("wicker_basket_02", Vector3(-3.4, 0, -1.7), 1.1, 1.6)


## La lave domptée : une rigole de pierre, trois marches, une vanne que l'on lève à la main.
func _rigole(_r: Dictionary) -> void:
	var feu := lave(1.9, 0.9, 0.0, 1.3)
	for k in 3:
		var y := 2.1 - 0.75 * k
		var z := -3.0 + 3.0 * k
		_bloc(_pierre(), Vector3(3.4, SOUS_SOL + y, 3.0), Vector3(0, -SOUS_SOL, z))
		for s in [-1.0, 1.0]:
			_bloc(_pierre_claire(), Vector3(0.55, 0.5, 3.0), Vector3(s * 1.2, y, z))
		_quad(feu, [Vector3(-0.95, y + 0.22, z + 1.5), Vector3(0.95, y + 0.22, z + 1.5), Vector3(0.95, y + 0.22, z - 1.5), Vector3(-0.95, y + 0.22, z - 1.5)], Vector3.UP, [Vector2(0, 3 * k + 3), Vector2(1, 3 * k + 3), Vector2(1, 3 * k), Vector2(0, 3 * k)])
		if k < 2:
			_quad(feu, [Vector3(-0.95, y - 0.53, z + 1.52), Vector3(0.95, y - 0.53, z + 1.52), Vector3(0.95, y + 0.22, z + 1.52), Vector3(-0.95, y + 0.22, z + 1.52)], Vector3.BACK, [Vector2(0, 0.75), Vector2(1, 0.75), Vector2(1, 0), Vector2(0, 0)])
	for s in [-1.0, 1.0]:
		_poutre(_sombre(), Vector3(s * 1.5, 1.2, 0.2), Vector3(s * 1.5, 4.1, 0.2), 0.24, 0.24)
	_poutre(_sombre(), Vector3(-1.9, 4.0, 0.2), Vector3(1.9, 4.0, 0.2), 0.26, 0.26)
	_boite(_fer_noir(), Vector3(2.0, 1.2, 0.12), _ici(Vector3(0, 2.75, 0.2)))
	_tube(_cuivre(), Vector3(0, 3.3, 0.2), Vector3(0, 4.9, 0.2), 0.07, 0.07, 8)
	_tour(_cuivre(), [Vector2(0.5, -0.05), Vector2(0.6, 0), Vector2(0.5, 0.05)], _ici(Vector3(0, 4.55, 0.2)), 16)
	_poser_lueur(Vector3(0, 2.4, 1.6), 2.4, 9.0)
