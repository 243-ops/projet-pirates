extends "res://scripts/lieux.gd"
## Un lieu d'un royaume (ville, village, camp…), posé au centre du lieu, à l'altitude 0.
## `batir()` pose les bâtisses, visibles de loin. `peupler()` pose habitants, objets et décor quand on approche.
## Les ennemis d'un camp apparaissent quand on arrive et s'en vont quand on est loin.

const Royaumes := preload("res://scripts/royaumes.gd")
const Batisses := preload("res://scripts/batisses_royaume.gd")
const Batisseur := preload("res://scripts/batisseur.gd")
const Navire := preload("res://scripts/navire.gd")
const BANDIT := "res://scenes/ennemis/bandit.tscn"
## Largeur, profondeur, hauteur, étage du bas en pierre, teinte des tuiles.
const MAISONS := [[6.4, 6.0, 3.2, false, Color.WHITE], [6.0, 8.0, 5.8, true, Color.WHITE], [6.2, 6.0, 5.8, false, Color(0.75, 0.62, 0.55)],
	[7.0, 8.0, 5.8, true, Color(0.8, 0.7, 0.62)], [6.0, 8.0, 3.3, true, Color(0.72, 0.6, 0.55)], [6.6, 10.0, 6.0, false, Color.WHITE]]
## Un camp vaincu se repeuple après tant de secondes.
const RETOUR := 420.0

static var _modeles := {}

var cle := ""
var fiche := {}
var donnees: GDScript
var terrain: Node3D
var niveau := 3
var bati := false
var peuple := false
var ennemis: Array[Node3D] = []
var chef: Node3D
var _vaincu_a := -1.0
var _detail: Node3D
var _camp_present := false


func _ready() -> void:
	pass  # Tout est construit à la demande, par royaume.gd.


func _au_sol(p: Vector3) -> Vector3:
	var q := transform * p
	return Vector3(p.x, terrain.altitude(q.x, q.z), p.z)


func _mission(quoi: String) -> Dictionary:
	return donnees.MISSIONS[quoi]


func _objets(_quoi: String, _m: Dictionary) -> void:
	pass  # Ils appartiennent au lieu où on les ramasse (« objets »), pas à celui du donneur.


# --- Bâtisses ---------------------------------------------------------------------

## Une bâtisse par image, pour ne pas figer le jeu.
func batir(vite := false) -> void:
	if bati:
		return
	bati = true
	for b in fiche.get("batisses", []):
		_batisse(b)
		if not vite:
			await get_tree().process_frame


func _batisse(b: Array) -> void:
	var ou := _au_sol(Vector3(b[1], 0, b[2]))
	var angle := deg_to_rad(b[3])
	var r: Dictionary = b[4].duplicate()
	r["palette"] = Royaumes.option(donnees, "PALETTE", {})
	var n: Node3D
	match b[0]:
		"maison":
			n = _maison(r["v"])
		"maison_posee":
			# Placée par royaume.gd : hauteur du plancher et angle donnés dans le repère de l'île.
			n = _maison(r["v"])
			ou.y = r["y"]
			angle -= rotation.y
		"boutique":
			n = Node3D.new()
			n.set_script(load("res://scenes/world/boutique.gd"))
			n.set("enseigne", r["nom"])
			n.set("largeur", r["l"])
			n.set("profondeur", r["p"])
			n.set("ambiance", r["ambiance"])
		"logis":
			n = Node3D.new()
			n.set_script(load("res://scenes/world/logis.gd"))
			n.set("id_logement", r["id"])
			n.set("enseigne", r["nom"])
			n.set("largeur", r["l"])
			n.set("profondeur", r["p"])
			n.set("hauteur_murs", 3.8)
			n.set("couleur_murs", Color(0.9, 0.84, 0.72))
			n.set("ambiance", "maison")
		"fontaine":
			n = Node3D.new()
			n.set_script(load("res://scenes/world/fontaine.gd"))
			n.scale = Vector3.ONE * 1.5
		"navire":
			n = Navire.construire(r["type"])
			ou.y = 0.0
		"courtine":
			var fin := _au_sol(Vector3(r["vers"][0], 0, r["vers"][1]))
			var base: float = terrain.altitude(position.x, position.z)
			r["a"] = ou - Vector3.UP * base
			r["b"] = fin - Vector3.UP * base
			n = Batisses.creer("courtine", r)
			ou = Vector3(0, base, 0)
		"palissade":
			var base := ou.y
			r["sol"] = func(x: float, z: float) -> float: return _au_sol(Vector3(x, 0, z)).y - base
			n = Batisses.creer("palissade", r)
		"ponton", "quai":
			ou.y = 2.4 if b[0] == "quai" else 2.36
			n = Batisses.creer(b[0], r)
		"chatelet", "tour_ronde", "donjon", "forge_royale":
			ou.y = terrain.altitude(position.x, position.z)
			n = Batisses.creer(b[0], r)
		_:
			n = Batisses.creer(b[0], r)
	n.name = "%s_%d" % [b[0], get_child_count()]
	n.position = ou
	n.rotation.y = angle
	add_child(n)


## Une maison du Medieval Village MegaKit, avec son soubassement. Chaque modèle n'est assemblé qu'une fois.
func _maison(v: int) -> Node3D:
	var genre := "%s %d" % [donnees.NOM, v]
	if not _modeles.has(genre):
		var m: Array = Royaumes.option(donnees, "MAISONS", MAISONS)[v]
		var palette: Dictionary = Royaumes.option(donnees, "PALETTE", {})
		var modele := Node3D.new()
		var groupe := Batisseur.construire(modele, m[0], m[1], m[2], m[3], m[4], true)
		_adopter(groupe, modele)
		var pierre := MeshInstance3D.new()
		pierre.name = "Soubassement"
		pierre.mesh = BoxMesh.new()
		pierre.mesh.size = Vector3(m[0] + 0.35, 4.6, m[1] + 0.35)
		pierre.mesh.material = Batisses._mur("UnevenBrick", 3.2, palette.get("pierre", Color(1.12, 1.08, 1.0)))
		pierre.position.y = -2.26
		modele.add_child(pierre)
		var seuil := MeshInstance3D.new()
		seuil.name = "Seuil"
		seuil.mesh = BoxMesh.new()
		seuil.mesh.size = Vector3(1.8, 0.5, 0.9)
		seuil.mesh.material = Batisses._mur("Brick", 2.6, palette.get("claire", Color(1.0, 0.97, 0.9)))
		seuil.position = Vector3(0, -0.2, m[1] * 0.5 + 0.55)
		modele.add_child(seuil)
		var corps := StaticBody3D.new()
		corps.name = "Murs"
		for c in [[Vector3(m[0] + 0.4, m[2] + 4.0, m[1] + 0.4), Vector3(0, m[2] * 0.5 - 2.0, 0)], [Vector3(m[0] * 0.5, 2.4, m[1]), Vector3(0, m[2] + 1.2, 0)]]:
			var f := CollisionShape3D.new()
			f.shape = BoxShape3D.new()
			f.shape.size = c[0]
			f.position = c[1]
			corps.add_child(f)
		modele.add_child(corps)
		_modeles[genre] = modele
	return _modeles[genre].duplicate()


func _adopter(_groupe: Node3D, modele: Node3D) -> void:
	# De très loin, une maison ne porte plus d'ombre : c'est ce qui coûte le plus.
	for m in modele.find_children("*", "MeshInstance3D", true, false):
		m.lod_bias = 0.7


# --- Habitants, décor, objets -------------------------------------------------------

func peupler(vite := false) -> void:
	if peuple:
		return
	peuple = true
	var i := 0
	for e in fiche.get("elements", []):
		_element(e, _au_sol(Vector3(e[1], 0, e[2])), 0.0)
		i += 1
		if not vite and i % 2 == 0:
			await get_tree().process_frame
	for p in fiche.get("pnj", []):
		_personne(p)
		if not vite:
			await get_tree().process_frame
	if fiche.has("coffre"):
		var k: Array = fiche["coffre"]
		var coffre: Node3D = load(COFFRE_SCENE).instantiate()
		coffre.recompense_or = [180, 240, 160, 200][absi(cle.hash()) % 4]
		# Les coffres d'Orvelane gardent leur ancien nom (sauvegardes).
		coffre.drapeau = "coffre_royaume_" + cle if id == "orvelane" else "coffre_%s_%s" % [id, cle]
		coffre.position = _au_sol(Vector3(k[0], 0, k[1]))
		coffre.rotation.y = deg_to_rad(k[2])
		add_child(coffre)
	for quoi in fiche.get("objets", {}):
		var lieux: Array = fiche["objets"][quoi]
		for j in lieux.size():
			_objet(quoi, _mission(quoi), j, _au_sol(Vector3(lieux[j][0], 0, lieux[j][1])))


func _element(e: Array, lieu: Vector3, lacet: float) -> void:
	if e[0] == "puits":
		var n := Batisses.creer("puits")
		n.position = lieu
		add_child(n)
		return
	var avant := get_child_count()
	super(e, lieu, lacet)
	# Les petits objets disparaissent au loin.
	for i in range(avant, get_child_count()):
		for m in get_child(i).find_children("*", "GeometryInstance3D", true, false):
			m.visibility_range_end = 160.0


func _modele(court: String, lieu: Vector3, taille: float, tourne: float, collision: bool) -> void:
	super(court, lieu, taille, tourne, collision)
	if not court.begins_with("n:") and not court.begins_with("k:"):
		get_child(-1).patine = Color.WHITE


func _personne(p: Dictionary) -> void:
	var lieu := _au_sol(Vector3(p["x"], 0, p["z"])) + Vector3.UP * float(p.get("h", 0.0))
	var q := p.duplicate()
	if p.has("vers"):
		q["rot"] = rad_to_deg(atan2(p["x"] - p["vers"][0], p["z"] - p["vers"][1]))
	_habitant(q, lieu, 0.0, Transform3D())
	var pnj := get_child(-1)
	if p.has("objectif"):
		pnj.dialogue_termine.connect(func(_pnj: Node3D):
			var o := Vector3(p["objectif"][0], 0, p["objectif"][1])
			o.y = terrain.altitude(o.x, o.z)
			GameState.definir_objectif(terrain.to_global(o)))
	if p.has("marche"):
		pnj.set_meta("suit_le_sol", true)


## Les promeneurs suivent le relief (promeneur.gd ne marche qu'à plat).
func _physics_process(_delta: float) -> void:
	if not peuple or not visible:
		return
	for n in get_children():
		if n.has_meta("suit_le_sol"):
			n.position.y = _au_sol(n.position).y


# --- Ennemis -------------------------------------------------------------------------

## Appelé quatre fois par seconde avec la distance du joueur au centre du lieu.
func surveiller_camp(distance: float) -> void:
	if not fiche.has("ennemis"):
		return
	if not _camp_present and distance < fiche["rayon"] + 85.0:
		if _vaincu_a < 0.0 or Time.get_ticks_msec() * 0.001 - _vaincu_a > RETOUR:
			_camp_present = true
			_vaincu_a = -1.0
			_faire_venir()
	elif _camp_present:
		ennemis = ennemis.filter(func(e): return is_instance_valid(e) and not e.mort)
		if ennemis.is_empty() and _vaincu_a < 0.0:
			_vaincu_a = Time.get_ticks_msec() * 0.001
		if distance > fiche["rayon"] + 150.0:
			_camp_present = false
			for e in ennemis:
				e.queue_free()
			ennemis.clear()


func _faire_venir() -> void:
	for e in fiche["ennemis"]:
		var b: Node3D = load(BANDIT).instantiate()
		b.role = e[2]
		b.vie_max = 40 + 30 * niveau
		b.degats = 4 + 3 * niveau
		b.armure = clampf(0.1 * (niveau - 2), 0.0, 0.4)
		b.butin = 8 * niveau
		b.vitesse = 4.3 + 0.2 * niveau
		_lacher(b, e[0], e[1])
	if fiche.has("chef") and not GameState.drapeaux.get("chef_" + id, false):
		chef = load(BANDIT).instantiate()
		chef.set_script(load("res://scenes/ennemis/chef.gd"))
		chef.id = id
		chef.vie_max = 160 + 90 * (niveau + 1)
		chef.degats = 8 + 3 * (niveau + 1)
		chef.butin = 60 * (niveau + 1)
		chef.vitesse = 4.6
		_lacher(chef, fiche["chef"][0], fiche["chef"][1])


func _lacher(b: Node3D, x: float, z: float) -> void:
	b.position = _au_sol(Vector3(x, 0, z)) + Vector3.UP * 0.3
	b.rotation.y = randf() * TAU
	add_child(b)
	ennemis.append(b)
