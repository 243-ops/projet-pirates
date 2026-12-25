extends RefCounted
## Les vagues, calculées de la même façon ici et dans scenes/world/ocean.gdshader :
## les bateaux montent et descendent vraiment avec l'eau.
## Pour changer la mer : VAGUES (le tableau est envoyé au shader par scenes/world/ocean.gd).

## Chaque vague : direction x, direction z, longueur (m), hauteur (m).
const VAGUES: Array[Vector4] = [
	Vector4(0.8, 0.6, 46.0, 0.34),
	Vector4(-0.45, 0.89, 27.0, 0.20),
	Vector4(0.98, -0.2, 15.0, 0.10),
	Vector4(-0.7, -0.71, 8.5, 0.05),
]
## La mer se calme sur cette distance autour des îles.
const ABRI := 45.0

## Temps de la mer (avancé par scenes/world/ocean.gd), en secondes.
static var temps := 0.0
## Îles : x, z, rayon.
static var iles: PackedVector3Array = []


## Sillage du bateau du joueur : x, z, âge, force (le plus récent en premier).
static var sillage: PackedVector4Array = []


static func laisser_trace(p: Vector3, puissance: float) -> void:
	if sillage.is_empty() or Vector2(sillage[0].x - p.x, sillage[0].y - p.z).length() > 2.6:
		sillage.insert(0, Vector4(p.x, p.z, 0.0, puissance))
		if sillage.size() > 24:
			sillage.resize(24)


static func vieillir_sillage(delta: float) -> void:
	for i in sillage.size():
		sillage[i].z += delta
	while not sillage.is_empty() and sillage[-1].z > 12.0:
		sillage.resize(sillage.size() - 1)


static func force(x: float, z: float) -> float:
	var f := 1.0
	for ile in iles:
		var d := Vector2(x - ile.x, z - ile.y).length() - ile.z
		f = minf(f, clampf(d / ABRI, 0.12, 1.0))
	return f


static func hauteur(x: float, z: float) -> float:
	var h := 0.0
	for v in VAGUES:
		var k := TAU / v.z
		var s := sin((x * v.x + z * v.y) * k + temps * sqrt(9.8 * k) * 0.8)
		# Crêtes plus pointues que les creux.
		h += v.w * (s + 0.35 * s * s - 0.17)
	return h * force(x, z)


## Fait flotter un bateau : hauteur, tangage et roulis selon la mer sous sa coque.
static func flotter(bateau: Node3D, longueur: float, largeur: float, delta: float) -> void:
	var avant := -bateau.global_basis.z
	avant.y = 0.0
	avant = avant.normalized()
	var droite := Vector3(-avant.z, 0.0, avant.x)
	var p := bateau.global_position
	var a := p + avant * longueur * 0.5
	var r := p - avant * longueur * 0.5
	var g := p - droite * largeur * 0.5
	var d := p + droite * largeur * 0.5
	var ha := hauteur(a.x, a.z)
	var hr := hauteur(r.x, r.z)
	var hg := hauteur(g.x, g.z)
	var hd := hauteur(d.x, d.z)
	var poids := clampf(4.0 * delta, 0.0, 1.0)
	bateau.position.y = lerpf(bateau.position.y, (ha + hr + hg + hd) * 0.25, poids)
	bateau.rotation.x = lerpf(bateau.rotation.x, atan2(ha - hr, longueur), poids)
	bateau.rotation.z = lerpf(bateau.rotation.z, atan2(hd - hg, largeur) * 0.8, poids)
