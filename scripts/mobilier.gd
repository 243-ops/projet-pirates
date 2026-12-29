extends Node3D
## Habille le mobilier provisoire (formes CSG) d'un quartier, d'après le nom des nœuds :
## tables, tabourets, tonneaux, bouteilles, pots, lampadaires, enclume, fontaine, puits…
## Les formes CSG deviennent invisibles mais gardent leurs collisions ; on les déplace dans l'éditeur.

const BOIS := preload("res://assets/materiaux/bois.tres")
const PIERRE := preload("res://assets/materiaux/paves.tres")
const Tourneur := preload("res://scripts/tourneur.gd")
const Importe := preload("res://scripts/modele_importe.gd")
const Matieres := preload("res://scripts/matieres.gd")
const Nature := preload("res://scripts/nature.gd")
const Usees := preload("res://scripts/vieilles_matieres.gd")
const PIRATE := "res://assets/quaternius/pirate-kit/"
const NATURE := "res://assets/quaternius/nature-megakit/"

var _fer := StandardMaterial3D.new()
var _terre := StandardMaterial3D.new()


func _ready() -> void:
	_fer.albedo_color = Color(0.32, 0.31, 0.32)
	_fer.metallic = 0.75
	_fer.roughness = 0.42
	_terre.albedo_color = Color(0.36, 0.17, 0.095)
	_terre.roughness = 0.9
	for n in find_children("*", "CSGShape3D", true, false):
		if not n.has_meta("genere"):
			_habiller(n, String(n.name).rstrip("0123456789"))


func _habiller(n: CSGShape3D, genre: String) -> void:
	var numero := absi(hash(String(n.get_path())))
	var h: float = n.height if n is CSGCylinder3D else 0.0
	match genre:
		"Table":
			var o := _cacher(n)
			var haut := h / 2.0
			Nature.poser(o, "round_wooden_table_01", Vector3(0, -haut, 0), numero % 360, h)
			var sur := func(nom: String, x: float, z: float, k := 0, e := 1.0) -> void: Nature.poser(o, nom, Vector3(x, haut, z), x * 900.0, e, k)
			sur.call("wooden_candlestick", 0.05, 0.03)
			_flamme(o, Vector3(0.05, haut + 0.215, 0.03))
			sur.call("brass_goblets", 0.32, 0.12, numero % 3, 0.72)
			sur.call("wine_bottles_01", -0.16, 0.18, numero % 4)
			if numero % 2:
				sur.call("jug_01", -0.05, -0.3, 0, 0.9)
				sur.call("brass_goblets", -0.38, -0.08, (numero + 1) % 3, 0.72)
			else:
				sur.call("wooden_cutting_board", 0.0, -0.33)
				sur.call("CheeseBox_01", 0.05, -0.33)
				_chope(o, Vector3(-0.36, haut, -0.05), 2.0)
		"Tabouret":
			var o := _cacher(n)
			Nature.poser(o, "wooden_stool_01", Vector3(0, -h / 2.0, 0), numero % 360, 1.02)
		"Tonneau":
			var o := _cacher(n)
			_modele(o, "res://assets/fabrique/fut.scn", n.radius * 2.0, Vector3(0, -h / 2.0, 0), numero % 360)
		"Bouteille", "Fiole":
			var o := _cacher(n)
			var r: float = n.radius * 0.8
			var verre := StandardMaterial3D.new()
			verre.albedo_color = [Color(0.02, 0.05, 0.025), Color(0.09, 0.035, 0.01), Color(0.03, 0.05, 0.07), Color(0.07, 0.015, 0.02)][numero % 4]
			verre.roughness = 0.08
			verre.backlight_enabled = true
			verre.backlight = verre.albedo_color
			var base := Vector3(0, -h / 2.0, 0)
			Tourneur.objet(o, [Vector2(0, 0), Vector2(r, 0), Vector2(r, h * 0.55), Vector2(r * 0.8, h * 0.68), Vector2(r * 0.3, h * 0.78), Vector2(r * 0.28, h), Vector2(0, h)], verre, base, 14)
			Tourneur.objet(o, [Vector2(r * 0.24, h), Vector2(r * 0.27, h * 1.08), Vector2(0, h * 1.08)], BOIS, base, 8)
		"Pot":
			var o := _cacher(n)
			Tourneur.objet(o, [Vector2(0, -0.2), Vector2(0.11, -0.2), Vector2(0.17, 0.02), Vector2(0.19, 0.02), Vector2(0.19, 0.07), Vector2(0.15, 0.07), Vector2(0, 0.03)], _terre, Vector3.ZERO, 14)
			o.add_to_group("pot_a_planter")  # fleuri par village_depart.gd
		"Lampadaire":
			var o := _cacher(n)
			Tourneur.objet(o, [Vector2(0.2, 0), Vector2(0.2, 0.12), Vector2(0.13, 0.2), Vector2(0.09, 0.3), Vector2(0.07, 1.4), Vector2(0.095, 1.46), Vector2(0.06, 1.54), Vector2(0.05, h - 0.1), Vector2(0.2, h - 0.02), Vector2(0.22, h + 0.02), Vector2(0, h + 0.02)], _fer, Vector3(0, -h / 2.0, 0), 12)
			var toit := Tourneur.objet(o, [Vector2(0.3, 0), Vector2(0.27, 0.05), Vector2(0.1, 0.22), Vector2(0.05, 0.24), Vector2(0.05, 0.3), Vector2(0, 0.34)], _fer, Vector3(0, h / 2.0 + 0.33, 0), 8)
			toit.rotation.y = PI / 8.0
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4.0
				Tourneur.objet(o, [Vector2(0.018, 0), Vector2(0.018, 0.34)], _fer, Vector3(cos(a) * 0.2, h / 2.0, sin(a) * 0.2), 6)
			var verre := n.get_node_or_null("Lanterne") as CSGBox3D
			if verre:
				verre.reparent(o, false)
				verre.size = Vector3(0.23, 0.31, 0.23)
				verre.position.y = h / 2.0 + 0.18
		"Fontaine":
			var o := _cacher(n)
			var f := Node3D.new()
			f.set_script(preload("res://scenes/world/fontaine.gd"))
			f.position.y = -h / 2.0
			o.add_child(f)
		"Puits":
			_cacher(n)  # dessiné par village_depart.gd
		"Enclume":
			# Billot cerclé, puis l'enclume : pieds évasés, taille fine, table et bigorne.
			var o := _cacher(n)
			var acier := Usees.metal(Color(0.42, 0.4, 0.39), 0.55)
			Tourneur.objet(o, [Vector2(0.33, 0), Vector2(0.3, 0.1), Vector2(0.29, 0.38), Vector2(0.27, 0.4), Vector2(0, 0.4)], Usees.bois(), Vector3(0, -0.4, 0), 18)
			for y in [-0.3, -0.08]:
				Tourneur.objet(o, [Vector2(0.305, 0), Vector2(0.312, 0.02), Vector2(0.3, 0.045)], acier, Vector3(0, y, 0), 18)
			var pied := Tourneur.objet(o, [Vector2(0.3, 0), Vector2(0.3, 0.05), Vector2(0.2, 0.1), Vector2(0.14, 0.16), Vector2(0.15, 0.2), Vector2(0.24, 0.24), Vector2(0.24, 0.25)], acier, Vector3.ZERO, 4)
			pied.rotation.y = PI / 4.0
			_boite(o, Vector3(0.52, 0.13, 0.2), Vector3(0.05, 0.31, 0), acier)
			var corne := Tourneur.objet(o, [Vector2(0.085, 0), Vector2(0.075, 0.12), Vector2(0.045, 0.24), Vector2(0.014, 0.34), Vector2(0, 0.345)], acier, Vector3(-0.2, 0.31, 0), 16)
			corne.rotation.z = PI / 2.0
		"Foyer":
			n.material = PIERRE
			var hotte := Tourneur.objet(n, [Vector2(1.25, 1.5), Vector2(1.2, 1.62), Vector2(0.5, 2.4), Vector2(0.5, 3.0)], PIERRE, Vector3(0, -0.5, 0), 4)
			hotte.rotation.y = PI / 4.0
			for c in [-0.95, 0.95]:
				_boite(n, Vector3(0.16, 0.9, 0.16), Vector3(c, 0.6, 0.65), Usees.bois())
		"Lame":
			var o := _cacher(n)
			var armes := ["Weapon_Cutlass", "Weapon_Sword_1", "Weapon_DoubleAxe", "Weapon_Axe"]
			var arme: Node3D = preload("res://scripts/armes.gd").forger(armes[n.get_index() % 4])
			arme.position.y = -0.35
			arme.scale = Vector3.ONE * 1.1
			o.add_child(arme)
		"Comptoir", "Etabli", "EtalTissus":
			var t: Vector3 = n.size
			n.material = Usees.usee("lambris", Color(0.95, 0.72, 0.52), 0.35, false, true)
			_boite(n, Vector3(t.x + 0.14, 0.07, t.z + 0.14), Vector3(0, t.y / 2.0, 0), Usees.bois())
			for c in [-1.0, 1.0]:
				_boite(n, Vector3(0.1, t.y, 0.06), Vector3(c * (t.x / 2.0 - 0.05), 0, t.z / 2.0 + 0.02), Usees.bois())
			_boite(n, Vector3(t.x, 0.12, 0.05), Vector3(0, -t.y / 2.0 + 0.08, t.z / 2.0 + 0.015), Usees.bois())
		"Etagere":
			# Un vrai meuble : fond, montants et planches.
			var o := _cacher(n)
			var t: Vector3 = n.size
			_boite(o, Vector3(t.x, t.y, 0.05), Vector3(0, 0, -t.z / 2.0), Usees.bois())
			for i in 4:
				_boite(o, Vector3(0.07, t.y, t.z), Vector3((i / 3.0 - 0.5) * (t.x - 0.07), 0, 0), Usees.bois())
			for y in [0.02, 0.27, 0.6, 0.97]:
				_boite(o, Vector3(t.x, 0.05, t.z + 0.04), Vector3(0, (y - 0.5) * t.y, 0.02), Usees.bois())
		"Tissu":
			var o := _cacher(n)
			for i in 3:
				var tissu: StandardMaterial3D = n.material.duplicate()
				tissu.albedo_color = (tissu.albedo_color as Color).darkened(0.12 * i + 0.1)
				tissu.normal_enabled = true
				tissu.normal_texture = Matieres.TISSU
				tissu.uv1_scale = Vector3(6, 8, 1)
				tissu.roughness = 0.95
				var r := 0.11
				var rouleau := Tourneur.objet(o, [Vector2(0, -0.42), Vector2(r, -0.42), Vector2(r, 0.42), Vector2(0, 0.42)], tissu, Vector3([-0.12, 0.12, 0.0][i], [0.07, 0.07, 0.25][i], 0), 14)
				rouleau.rotation.x = PI / 2.0


## Cache la forme CSG et renvoie un nœud au même endroit pour recevoir le vrai modèle.
func _cacher(n: CSGShape3D) -> Node3D:
	var remplacant := Node3D.new()
	remplacant.name = String(n.name) + "Modele"
	remplacant.transform = n.transform
	n.get_parent().add_child(remplacant)
	n.hide()
	return remplacant


func _boite(parent: Node, taille: Vector3, p: Vector3, matiere: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = taille
	m.mesh = b
	m.material_override = matiere
	m.position = p
	parent.add_child(m)


func _modele(parent: Node, chemin: String, longueur: float, p: Vector3, tourne: float) -> void:
	var m := Importe.new()
	m.longueur = longueur
	m.scene = load(chemin)
	m.position = p
	m.rotation.y = deg_to_rad(tourne)
	parent.add_child(m)


func _chope(parent: Node, p: Vector3, angle: float) -> void:
	var c := Tourneur.objet(parent, [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.05, 0.13), Vector2(0.042, 0.13), Vector2(0.042, 0.11), Vector2(0, 0.115)], BOIS, p, 12)
	var anse := MeshInstance3D.new()
	var tore := TorusMesh.new()
	tore.inner_radius = 0.026
	tore.outer_radius = 0.04
	tore.rings = 12
	tore.ring_segments = 6
	anse.mesh = tore
	anse.material_override = _fer
	anse.rotation.x = PI / 2.0
	anse.position = Vector3(0.065, 0.065, 0)
	c.add_child(anse)
	c.rotation.y = angle * 2.0


func _flamme(parent: Node, p: Vector3) -> void:
	var feu := StandardMaterial3D.new()
	feu.albedo_color = Color(1.0, 0.7, 0.25)
	feu.emission_enabled = true
	feu.emission = Color(1.0, 0.6, 0.2)
	feu.emission_energy_multiplier = 6.0
	Tourneur.objet(parent, [Vector2(0, 0), Vector2(0.014, 0.024), Vector2(0, 0.08)], feu, p, 8)


func _bougie(parent: Node, p: Vector3) -> void:
	var cire := StandardMaterial3D.new()
	cire.albedo_color = Color(0.92, 0.85, 0.68)
	cire.emission_enabled = true
	cire.emission = Color(0.5, 0.25, 0.08)
	Tourneur.objet(parent, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.08, 0.02), Vector2(0, 0.02)], _fer, p, 12)
	Tourneur.objet(parent, [Vector2(0.03, 0.02), Vector2(0.028, 0.14), Vector2(0, 0.135)], cire, p, 10)
	var feu := StandardMaterial3D.new()
	feu.albedo_color = Color(1.0, 0.7, 0.25)
	feu.emission_enabled = true
	feu.emission = Color(1.0, 0.6, 0.2)
	feu.emission_energy_multiplier = 5.0
	Tourneur.objet(parent, [Vector2(0, 0.14), Vector2(0.012, 0.16), Vector2(0, 0.21)], feu, p, 8)
