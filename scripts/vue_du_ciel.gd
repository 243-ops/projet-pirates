extends RefCounted
## Un royaume peint vu du ciel, à partir de son relief : pour la carte du monde et la mini-carte.
## Le calcul se fait en arrière-plan (une seule fois) pour ne pas figer le jeu.

const Royaumes = preload("res://scripts/royaumes.gd")
const COTE := 460
## Demi-largeur du pays peint (m), autour du centre de l'île.
const DEMI := 460.0

## Royaume → image finie ; royaume → calcul en cours.
static var textures := {}
static var _taches := {}
static var _images := {}


## À appeler souvent : lance le calcul, puis rend l'image quand elle est prête (null avant).
static func royaume(roy: Node3D) -> ImageTexture:
	if roy == null:
		return null
	var id: String = roy.id
	if textures.has(id):
		return textures[id]
	if not _taches.has(id):
		var sol: Node3D = roy.terrain
		if sol == null or sol.hauteurs.is_empty() or sol.masques == null:
			return null
		var toits: Array[Vector3] = roy._place_prise.duplicate()
		_images[id] = null
		_taches[id] = WorkerThreadPool.add_task(_peindre.bind(id, sol.hauteurs, sol.masques, sol.TAILLE, toits))
	elif WorkerThreadPool.is_task_completed(_taches[id]):
		WorkerThreadPool.wait_for_task_completion(_taches[id])
		textures[id] = ImageTexture.create_from_image(_images[id])
	return textures.get(id)


static func _peindre(id: String, hauteurs: PackedFloat32Array, masques: Image, taille: int, toits: Array[Vector3]) -> void:
	var image := Image.create(COTE, COTE, true, Image.FORMAT_RGBA8)
	var donnees: GDScript = Royaumes.DONNEES[id]
	var lac: Dictionary = Royaumes.option(donnees, "LAC", {"eau": -100.0, "centre": Vector2.ZERO, "rayon": 0.0})
	# Couleurs du pays : pré, culture, forêt, hauteurs, sommet, plage.
	var teintes: Dictionary = Royaumes.option(donnees, "COULEURS_CARTE", {})
	var pre: Color = teintes.get("pre", Color(0.47, 0.6, 0.31))
	var haut: Color = teintes.get("haut", Color(0.55, 0.52, 0.48))
	var sommet: Color = teintes.get("sommet", Color(0.93, 0.95, 0.97))
	var plage: Color = teintes.get("plage", Color(0.9, 0.82, 0.6))
	var champ: Color = teintes.get("champ", Color(0.86, 0.72, 0.36))
	var masque := Vector2(masques.get_size())
	for j in COTE:
		for i in COTE:
			var x := (float(i) / COTE * 2.0 - 1.0) * DEMI
			var z := (float(j) / COTE * 2.0 - 1.0) * DEMI
			var k := clampi(int(z + 512.0), 4, taille - 1) * taille + clampi(int(x + 512.0), 4, taille - 1)
			var y := hauteurs[k]
			if y < 0.0:
				if y > -5.0:
					image.set_pixel(i, j, Color(0.55, 0.8, 0.8, 0.25 * (1.0 + y / 5.0)))
				continue
			var m := masques.get_pixel(clampi(int((x + 512.0) / 1024.0 * masque.x), 0, int(masque.x) - 1), clampi(int((z + 512.0) / 1024.0 * masque.y), 0, int(masque.y) - 1))
			var c := pre.lerp(champ, m.g).lerp(Color(0.2, 0.36, 0.2), m.b * 0.85)
			c = c.lerp(haut, smoothstep(48.0, 80.0, y)).lerp(sommet, smoothstep(92.0, 112.0, y))
			c = c.lerp(plage, 1.0 - smoothstep(0.8, 2.6, y))
			c = c.lerp(Color(0.93, 0.86, 0.7), smoothstep(0.2, 0.5, m.r) * 0.9)
			if y < lac["eau"] and Vector2(x, z).distance_to(lac["centre"]) < lac["rayon"] + 6.0:
				c = Color(0.25, 0.48, 0.58)
			var ombre := (y - hauteurs[k - 4 * taille - 4]) * 0.09
			image.set_pixel(i, j, c.lightened(clampf(ombre, 0.0, 0.35)) if ombre > 0.0 else c.darkened(clampf(-ombre, 0.0, 0.4)))
	# Les maisons : un carré de tuiles à leur emplacement.
	for t in toits:
		if t.z > 0.0:
			var demi := maxi(int(t.z * 0.5 * COTE / (DEMI * 2.0)), 1)
			var p := Vector2i(((Vector2(t.x, t.y) / DEMI + Vector2.ONE) * 0.5 * COTE).round())
			image.fill_rect(Rect2i(p - Vector2i.ONE * demi, Vector2i.ONE * (demi * 2 + 1)), Color(0.62, 0.3, 0.2))
	image.generate_mipmaps()
	_images[id] = image
