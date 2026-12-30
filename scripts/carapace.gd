extends RefCounted
## La carapace de la Vieille Dormeuse : sa forme, ses écailles, la plaie ouverte par les écailleurs, les montées. relief.gd en fait le sol de
## l'île ; outils/masque_dormeuse.py recopie ces tables et ces formules pour peindre le plan du sol : changer les deux ensemble.
## Repère de la tortue : x vers la tête, y (z dans l'espace) vers son flanc gauche.

const Lieux := preload("res://scripts/lieux.gd")
const ID := "dormeuse"
## Où regarde la tête (degrés, 0 = vers le centre du monde).
const AXE := 100.0
const DEMI := Vector2(38.0, 33.0)
const HAUT := 12.6
## Le village tient sur la plus haute écaille.
const PLACE := 9.6
## Écailles : la file du dos, puis les flancs ; le bord est découpé en RAYONS.
const GERMES := [Vector2(26, 0), Vector2(13, 0), Vector2(0, 0), Vector2(-13, 0), Vector2(-26, 0), Vector2(20, 17), Vector2(6.5, 17), Vector2(-6.5, 17), Vector2(-20, 17),
	Vector2(20, -17), Vector2(6.5, -17), Vector2(-6.5, -17), Vector2(-20, -17)]
const BORD := 0.85
const RAYONS := 26
## La plaie : centre, rayon, et la brèche vers la plage.
const PLAIE := Vector2(-5.16, -29.25)
const RAYON_PLAIE := 9.5
## Montées : pied, haut, largeur.
const MONTEES := [[Vector2(15.5, -37.5), Vector2(12.8, -18.5), 2.8], [Vector2(-14.5, 38.5), Vector2(-13.0, 19.0), 2.8]]


static func axe() -> Vector2:
	return Lieux._direction(ID, AXE)


## Du repère de la tortue à celui de l'île.
static func ici(q: Vector2) -> Vector2:
	var a := axe()
	return a * q.x + Vector2(-a.y, a.x) * q.y


static func dans(p: Vector2) -> Vector2:
	var a := axe()
	return Vector2(p.dot(a), p.dot(Vector2(-a.y, a.x)))


static func repere() -> Transform3D:
	var a := axe()
	return Transform3D(Basis(Vector3(a.x, 0, a.y), Vector3.UP, Vector3(-a.y, 0, a.x)), Vector3.ZERO)


## Distance au joint le plus proche (m).
static func joint(q: Vector2) -> float:
	var e := (q / DEMI).length()
	var bord := absf(e - BORD) * 33.0
	if e > BORD:
		var a := fposmod(atan2(q.y / DEMI.y, q.x / DEMI.x) / TAU * RAYONS, 1.0)
		return minf(bord, minf(a, 1.0 - a) * TAU / RAYONS * q.length())
	var d1 := 1e9
	var d2 := 1e9
	var g1 := Vector2.ZERO
	var g2 := Vector2.ZERO
	for g: Vector2 in GERMES:
		var d := q.distance_squared_to(g)
		if d < d1:
			d2 = d1
			g2 = g1
			d1 = d
			g1 = g
		elif d < d2:
			d2 = d
			g2 = g
	return minf(bord, (d2 - d1) / (2.0 * g1.distance_to(g2)))


## Part de carapace restante (0 dans la plaie).
static func reste(q: Vector2) -> float:
	var dehors := PLAIE.normalized()
	var t := clampf((q - PLAIE).dot(dehors), 0.0, 20.0)
	var d := q.distance_to(PLAIE + dehors * t) + 0.55 * sin(q.x * 1.3) + 0.4 * sin(q.y * 1.7 + 2.0) + (2.2 if t > 0.0 else 0.0) * smoothstep(0.0, 6.0, t)
	return smoothstep(RAYON_PLAIE, RAYON_PLAIE + 4.2, d)


## Hauteur du dessus de la carapace (très bas en dehors).
static func hauteur(q: Vector2) -> float:
	var e := (q / DEMI).length()
	if e >= 1.0:
		return -20.0
	var h := HAUT * 1.06 * pow(1.0 - e * e, 0.6)
	var j := joint(q)
	# Le joint se comble sous les pas, du haut des montées jusqu'au village.
	var creux := 0.85
	for m: Array in MONTEES:
		var pas := Geometry2D.get_closest_point_to_segment(q, m[1], Vector2.ZERO).distance_to(q)
		creux = minf(creux, lerpf(0.12, 0.85, smoothstep(1.4, 3.2, pas)))
	h += 0.75 * smoothstep(0.0, 5.0, j) - creux * (1.0 - smoothstep(0.3, 1.7, j)) * smoothstep(1.0, 0.93, e)
	h = lerpf(h, HAUT, 1.0 - smoothstep(PLACE, PLACE + 3.5, q.length()))
	return lerpf(-0.5, h, reste(q))
