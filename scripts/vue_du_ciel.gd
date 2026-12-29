extends RefCounted
## Le royaume d'Orvelane peint vu du ciel, à partir de son relief : pour la carte du monde et la mini-carte.
## Le calcul se fait en arrière-plan (une seule fois) pour ne pas figer le jeu.

const Orvelane = preload("res://scripts/orvelane.gd")
const COTE := 460
## Demi-largeur du pays peint (m), autour du centre de l'île.
const DEMI := 460.0

static var texture: ImageTexture
static var _tache := -1
static var _image: Image


## À appeler souvent : lance le calcul, puis rend l'image quand elle est prête (null avant).
static func royaume(roy: Node3D) -> ImageTexture:
	if texture or roy == null:
		return texture
	if _tache < 0:
		var sol: Node3D = roy.terrain
		if sol == null or sol.hauteurs.is_empty() or sol.masques == null:
			return null
		var toits: Array[Vector3] = roy._place_prise.duplicate()
		_tache = WorkerThreadPool.add_task(_peindre.bind(sol.hauteurs, sol.masques, sol.TAILLE, toits))
	elif WorkerThreadPool.is_task_completed(_tache):
		WorkerThreadPool.wait_for_task_completion(_tache)
		texture = ImageTexture.create_from_image(_image)
	return texture


static func _peindre(hauteurs: PackedFloat32Array, masques: Image, taille: int, toits: Array[Vector3]) -> void:
	var image := Image.create(COTE, COTE, true, Image.FORMAT_RGBA8)
	var lac: Dictionary = Orvelane.LAC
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
			var c := Color(0.47, 0.6, 0.31).lerp(Color(0.86, 0.72, 0.36), m.g).lerp(Color(0.2, 0.36, 0.2), m.b * 0.85)
			c = c.lerp(Color(0.55, 0.52, 0.48), smoothstep(48.0, 80.0, y)).lerp(Color(0.93, 0.95, 0.97), smoothstep(92.0, 112.0, y))
			c = c.lerp(Color(0.9, 0.82, 0.6), 1.0 - smoothstep(0.8, 2.6, y))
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
	_image = image
